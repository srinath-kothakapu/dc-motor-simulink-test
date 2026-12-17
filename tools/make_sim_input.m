function in = make_sim_input(model, scenario)
%MAKE_SIM_INPUT SimulationInput with all parameters and scenario settings.
p  = motor_params();
sc = scenarios(scenario);
in = Simulink.SimulationInput(model);
vars = [fieldnames(p); fieldnames(sc)];
vals = [struct2cell(p); struct2cell(sc)];
for k = 1:numel(vars)
    in = in.setVariable(vars{k}, vals{k});
end
end
