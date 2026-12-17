function s = sim_signals(out)
%SIM_SIGNALS Logged outputs as plain vectors.
%   s.t, s.w (speed, rpm), s.i (current, A), s.v (voltage, V) on the 50 us
%   grid; s.tr, s.ref (ramped reference, rpm) on the 1 ms grid.
y = out.yout;
r = y.getElement(1).Values;   % ref_rpm
w = y.getElement(2).Values;   % speed_rpm
i = y.getElement(3).Values;   % current_A
v = y.getElement(4).Values;   % voltage_V
s.tr  = r.Time;  s.ref = r.Data(:);
s.t   = w.Time;  s.w   = w.Data(:);
s.i   = interp1(i.Time, i.Data(:), s.t, 'previous', 'extrap');
s.v   = interp1(v.Time, v.Data(:), s.t, 'previous', 'extrap');
end
