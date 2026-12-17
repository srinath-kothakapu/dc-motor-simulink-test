function [ok, msg] = evaluate_requirement(id, s, scenario)
%EVALUATE_REQUIREMENT Checks one requirement on simulated signals.
%   Used by the MATLAB unit tests and by the Simulink Test custom criteria,
%   so both check exactly the same thing. Limits are from
%   requirements/requirements.csv.
switch id
    case 'REQ-01'   % overshoot <= 10 %
        os = (max(s.w) - 200) / 200 * 100;
        ok = os <= 10;
        msg = sprintf('peak %.1f rpm, overshoot %.1f %% (limit 10 %%)', max(s.w), os);

    case 'REQ-02'   % within +-2 % after 0.5 s, end error <= 1 rpm
        t_in = last_outside(s, 200, 4, 0);
        err  = abs(s.w(end) - 200);
        ok = t_in <= 0.5 && err <= 1;
        msg = sprintf('within 2 %% from %.3f s (limit 0.5 s), end error %.2f rpm (limit 1 rpm)', t_in, err);

    case 'REQ-03'   % current <= 3 A (+1 % tolerance) on a hard start
        imax = max(abs(s.i));
        ok = imax <= 3.03;
        msg = sprintf('max current %.3f A (limit 3.0 A + 1 %%)', imax);

    case 'REQ-04'   % reference ramp <= 800 rpm/s
        rate = max(abs(diff(s.ref) ./ diff(s.tr)));
        ok = rate <= 800 * 1.0001;
        msg = sprintf('max reference slope %.1f rpm/s (limit 800 rpm/s)', rate);

    case 'REQ-05'   % 0.5 N m load step: dip <= 15 %, back within 2 % in 0.5 s
        after = s.t >= 1.0;
        low = min(s.w(after));
        dip = (200 - low) / 200 * 100;
        t_rec = last_outside(s, 200, 4, 1.0) - 1.0;
        ok = dip <= 15 && t_rec <= 0.5;
        msg = sprintf('lowest %.1f rpm, dip %.1f %% (limit 15 %%), back within 2 %% after %.3f s (limit 0.5 s)', low, dip, t_rec);

    case 'REQ-06'   % reversal: current <= 3 A, within 2 % of -200 rpm in 1 s
        imax = max(abs(s.i));
        t_rev = last_outside(s, -200, 4, 1.0) - 1.0;
        ok = imax <= 3.03 && t_rev <= 1.0;
        msg = sprintf('max current %.3f A (limit 3.0 A), within 2 %% of -200 rpm after %.3f s (limit 1.0 s)', imax, t_rev);

    case 'REQ-07'   % supply 12 V -> 10 V: speed within +-2 %
        dev = max(abs(s.w(s.t >= 1.0) - 200));
        ok = dev <= 4;
        msg = sprintf('max speed deviation after the drop %.2f rpm (limit 4 rpm)', dev);

    case 'REQ-08'   % back-to-back against the independent Python model
        ref = readmatrix(fullfile(project_root(), 'reference', [scenario '.csv']), 'NumHeaderLines', 1);
        tr = ref(:, 1);
        dw = max(abs(interp1(s.t, s.w, tr) - ref(:, 4)));
        di = max(abs(interp1(s.t, s.i, tr) - ref(:, 5)));
        ok = dw <= 2 && di <= 0.05;
        msg = sprintf('max difference %.3f rpm (limit 2 rpm), %.4f A (limit 0.05 A)', dw, di);

    otherwise
        error('evaluate_requirement:unknown', 'No check for %s', id);
end
end

function t = last_outside(s, target, tol, t0)
% last time after t0 the speed was outside target +- tol (t0 if never)
idx = find(s.t >= t0 & abs(s.w - target) > tol, 1, 'last');
if isempty(idx)
    t = t0;
else
    t = s.t(idx);
end
end
