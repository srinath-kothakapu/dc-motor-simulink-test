function file = create_test_file()
%CREATE_TEST_FILE Creates simulink_test/DCMotorRequirements.mldatx.
%   One Simulink Test simulation test case per requirement. The preload
%   callback sets up the scenario, the custom criteria call the same
%   evaluate_requirement function as the MATLAB unit tests.
root  = project_root();
model = 'dc_motor_speed_control';
file  = fullfile(root, 'simulink_test', 'DCMotorRequirements.mldatx');
sltest.testmanager.clear;
if isfile(file), delete(file); end

req = readtable(fullfile(root, 'requirements', 'requirements.csv'), ...
    'TextType', 'string', 'Delimiter', ',');
tf = sltest.testmanager.TestFile(file);
ts = tf.getTestSuites();
ts = ts(1);
ts.Name = 'Requirements';
old = ts.getTestCases();

for r = 1:height(req)
    id = char(req.id(r));
    if req.scenario(r) == "all"
        scen = scenarios();
    else
        scen = {char(req.scenario(r))};
    end
    for k = 1:numel(scen)
        tc = ts.createTestCase('simulation', sprintf('%s %s', id, scen{k}));
        setProperty(tc, 'Model', model);
        setProperty(tc, 'PreloadCallback', sprintf('scenario_to_base(''%s'');', scen{k}));
        tc.Description = char(req.text(r));
        try
            tc.Tags = id;
        catch
        end
        cc = getCustomCriteria(tc);
        cc.Enabled = true;
        cc.Callback = sprintf(['s = sim_signals(test.sltest_simout);\n' ...
            '[ok, msg] = evaluate_requirement(''%s'', s, ''%s'');\n' ...
            'test.verifyTrue(ok, msg);'], id, scen{k});
    end
end
for k = 1:numel(old)
    remove(old(k));
end
saveToFile(tf);
fprintf('Created %s\n', file);
end
