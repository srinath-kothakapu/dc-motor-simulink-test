function scenario_to_base(scenario)
%SCENARIO_TO_BASE Puts parameters and scenario settings into the base
%   workspace, for running the model by hand or from Simulink Test.
p  = motor_params();
sc = scenarios(scenario);
vars = [fieldnames(p); fieldnames(sc)];
vals = [struct2cell(p); struct2cell(sc)];
for k = 1:numel(vars)
    assignin('base', vars{k}, vals{k});
end
end
