function sc = scenarios(name)
%SCENARIOS Test scenario settings. scenarios() returns the list of names.
%   Times in s, speeds in rpm at the output shaft, load in N m, voltage in V.
names = {'step_200', 'hard_start_300', 'load_step', 'reverse', 'supply_drop'};
if nargin == 0
    sc = names;
    return
end

% default: 0 -> 200 rpm at t = 0 with the 800 rpm/s ramp, no load, 12 V
sc = struct('t_end', 1.5, 'ref0', 0, 'ref1', 200, 't_ref', 0, ...
            'ramp_rate', 800, 'TL', 0, 't_load', 100, ...
            'vbus0', 12, 'vbus1', 12, 't_vbus', 100);

switch name
    case 'step_200'
    case 'hard_start_300'      % no ramp: the current limit has to hold
        sc.t_end = 1.0; sc.ref1 = 300; sc.ramp_rate = 1e9;
    case 'load_step'           % 0.5 N m at the output shaft at t = 1 s
        sc.t_end = 2.0; sc.TL = 0.5; sc.t_load = 1.0;
    case 'reverse'             % +200 -> -200 rpm at t = 1 s
        sc.t_end = 2.0; sc.ref0 = 200; sc.ref1 = -200; sc.t_ref = 1.0;
    case 'supply_drop'         % supply 12 V -> 10 V at t = 1 s
        sc.t_end = 2.0; sc.vbus1 = 10; sc.t_vbus = 1.0;
    otherwise
        error('scenarios:unknown', 'Unknown scenario "%s"', name);
end
end
