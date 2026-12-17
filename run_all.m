function run_all()
%RUN_ALL Builds the model, runs the requirement tests, writes the
%   traceability matrix and the plots. Errors if any test fails.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'model'), fullfile(root, 'params'), fullfile(root, 'tools'), ...
        fullfile(root, 'tests'), fullfile(root, 'simulink_test'));

build_model();

results_dir = fullfile(root, 'results');
if ~isfolder(results_dir), mkdir(results_dir); end
if isfile(fullfile(results_dir, 'measured.tsv')), delete(fullfile(results_dir, 'measured.tsv')); end

import matlab.unittest.TestSuite
import matlab.unittest.TestRunner
import matlab.unittest.plugins.XMLPlugin
suite  = TestSuite.fromClass(?MotorRequirementsTest);
runner = TestRunner.withTextOutput;
runner.addPlugin(XMLPlugin.producingJUnitFormat(fullfile(results_dir, 'junit.xml')));
results = runner.run(suite);
disp(table(results));

trace_matrix(suite, results);
plot_results();

if any([results.Failed]) || any([results.Incomplete])
    error('run_all:failed', 'Requirement tests failed, see docs/traceability.md');
end
end
