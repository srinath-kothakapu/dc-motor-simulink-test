function run_simulink_test()
%RUN_SIMULINK_TEST Runs the requirement tests in Simulink Test.
root = project_root();
file = create_test_file();
sltest.testmanager.load(file);
rs = sltest.testmanager.run;
fprintf('Simulink Test: %d passed, %d failed of %d\n', rs.NumPassed, rs.NumFailed, rs.NumTotal);
try
    sltest.testmanager.report(rs, fullfile(root, 'results', 'simulink_test_report.pdf'), ...
        'IncludeTestResults', 0, 'IncludeSimulationSignalPlots', false);
catch e
    fprintf('Report skipped: %s\n', e.message);
end
sltest.testmanager.clear;
if rs.NumFailed > 0 || rs.NumPassed ~= rs.NumTotal
    error('run_simulink_test:failed', 'Simulink Test cases failed');
end
end
