function s = run_scenario(scenario, model)
%RUN_SCENARIO Simulates one scenario and returns the logged signals.
if nargin < 2, model = 'dc_motor_speed_control'; end
out = sim(make_sim_input(model, scenario));
if ~isempty(out.ErrorMessage)
    error('run_scenario:sim', '%s', out.ErrorMessage);
end
s = sim_signals(out);
end
