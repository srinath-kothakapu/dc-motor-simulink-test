"""Independent reference model of the DC motor speed control (Python).

Same structure as the Simulink model: continuous motor (RK4, 50 us step),
speed PI at 1 kHz with a 3 A current limit, current PI at 20 kHz limited to
12 V and then to the actual supply voltage, 800 rpm/s reference ramp. Discrete PIs use forward
Euler and clamping anti-windup like the Simulink Discrete PID block.
Used to produce reference/*.csv for the back-to-back test.
"""
import math, csv, sys

P = dict(R=2.18, L=1.0e-3, ke=0.011, J=3.1e-6, B=2.1e-6, gear=30.0)
RPM = 60 / (2 * math.pi)            # rad/s -> rpm
TS_I, TS_W = 5e-5, 1e-3
KP_W, KI_W, I_MAX = 0.06, 0.6, 3.0
KP_I = 6.3; KI_I = KP_I * P["R"] / P["L"]
V_NOM = 12.0                        # internal limit of the current PI
RAMP = 800.0


class PI:
    def __init__(s, kp, ki, ts): s.kp, s.ki, s.ts, s.x = kp, ki, ts, 0.0
    def step(s, e, lim):
        u = s.kp * e + s.x
        y = max(-lim, min(lim, u))
        sat = y != u
        if not (sat and (e * u) > 0):            # clamping anti-windup
            s.x += s.ki * s.ts * e
        return y


def deriv(st, v, load):
    i, w = st
    di = (v - P["R"] * i - P["ke"] * w) / P["L"]
    dw = (P["ke"] * i - P["B"] * w - load / P["gear"]) / P["J"]
    return di, dw


def run(t_end, ref, load=lambda t: 0.0, vbus=lambda t: 12.0, ramp=True):
    st = [0.0, 0.0]; pw, pi_ = PI(KP_W, KI_W, TS_W), PI(KP_I, KI_I, TS_I)
    r_ramp = 0.0; i_ref = 0.0; v = 0.0; out = []
    n = int(round(t_end / TS_I)); per = int(round(TS_W / TS_I))
    for k in range(n + 1):
        t = k * TS_I
        w_out = st[1] / P["gear"] * RPM
        out.append((t, ref(t), r_ramp, w_out, st[0], v))
        if k == n: break
        if k % per == 0:
            target = ref(t)
            if ramp:
                d = max(-RAMP * TS_W, min(RAMP * TS_W, target - r_ramp)); r_ramp += d
            else:
                r_ramp = target
            i_ref = pw.step(r_ramp - w_out, I_MAX)
        vb = vbus(t)
        v = max(-vb, min(vb, pi_.step(i_ref - st[0], V_NOM)))   # PI, then the actual supply
        # RK4 over one 50 us step, v and load held
        L = load(t)
        a = deriv(st, v, L)
        b = deriv([st[0] + a[0]*TS_I/2, st[1] + a[1]*TS_I/2], v, L)
        c = deriv([st[0] + b[0]*TS_I/2, st[1] + b[1]*TS_I/2], v, L)
        d_ = deriv([st[0] + c[0]*TS_I, st[1] + c[1]*TS_I], v, L)
        st = [st[j] + TS_I/6*(a[j] + 2*b[j] + 2*c[j] + d_[j]) for j in range(2)]
    return out


def settle(out, target, tol, t0=0.0):
    """Last time (after t0) the speed was outside target +- tol."""
    last = t0
    for o in out:
        if o[0] >= t0 and abs(o[3] - target) > tol:
            last = o[0]
    return last


SCEN = {
    "step_200":  dict(t_end=1.5, ref=lambda t: 200.0),
    "hard_start_300": dict(t_end=1.0, ref=lambda t: 300.0, ramp=False),
    "load_step": dict(t_end=2.0, ref=lambda t: 200.0, load=lambda t: 0.5 if t >= 1.0 else 0.0),
    "reverse":   dict(t_end=2.0, ref=lambda t: 200.0 if t < 1.0 else -200.0),
    "supply_drop": dict(t_end=2.0, ref=lambda t: 200.0, vbus=lambda t: 12.0 if t < 1.0 else 10.0),
}

if __name__ == "__main__":
    for name, sc in SCEN.items():
        out = run(**sc)
        w = [o[3] for o in out]; i = [abs(o[4]) for o in out]
        print(f"{name:15s} peak {max(w):7.2f} min {min(w):8.2f} end {w[-1]:7.2f} max|i| {max(i):5.3f}", end="")
        if name == "step_200": print(f"  last outside 2%: {settle(out,200,4):.3f}")
        elif name == "load_step":
            low = min(o[3] for o in out if o[0] >= 1.0); print(f"  low {low:.1f} last outside 2% {settle(out,200,4,1.0):.3f}")
        elif name == "reverse": print(f"  last outside 2% of -200: {settle(out,-200,4,1.0):.3f}")
        elif name == "supply_drop":
            dev = max(abs(o[3]-200) for o in out if o[0] >= 1.0); print(f"  max dev after drop {dev:.2f}")
        else: print()
        if "--csv" in sys.argv:
            with open(f"reference/{name}.csv", "w", newline="") as f:
                wr = csv.writer(f); wr.writerow(["t_s", "ref_rpm", "ramp_rpm", "speed_rpm", "current_A", "voltage_V"])
                for o in out[::20]: wr.writerow([f"{x:.6g}" for x in o])
