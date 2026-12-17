classdef MotorRequirementsTest < matlab.unittest.TestCase
    %MOTORREQUIREMENTSTEST Requirements-based tests for the Simulink model.
    %   Each test is tagged with the requirement it verifies; trace_matrix
    %   turns the tags and results into docs/traceability.md.

    properties (Constant)
        Model = 'dc_motor_speed_control'
    end

    properties (TestParameter)
        scenario = scenarios()
    end

    methods (TestClassSetup)
        function loadModel(tc)
            load_system(tc.Model);
            tc.addTeardown(@close_system, tc.Model, 0);
        end
    end

    methods (Test, TestTags = {'REQ-01'})
        function stepOvershoot(tc)
            tc.check('REQ-01', 'step_200');
        end
    end

    methods (Test, TestTags = {'REQ-02'})
        function stepSettling(tc)
            tc.check('REQ-02', 'step_200');
        end
    end

    methods (Test, TestTags = {'REQ-03'})
        function hardStartCurrentLimit(tc)
            tc.check('REQ-03', 'hard_start_300');
        end
    end

    methods (Test, TestTags = {'REQ-04'})
        function referenceRamp(tc)
            tc.check('REQ-04', 'step_200');
        end
    end

    methods (Test, TestTags = {'REQ-05'})
        function loadStep(tc)
            tc.check('REQ-05', 'load_step');
        end
    end

    methods (Test, TestTags = {'REQ-06'})
        function reversal(tc)
            tc.check('REQ-06', 'reverse');
        end
    end

    methods (Test, TestTags = {'REQ-07'})
        function supplyDrop(tc)
            tc.check('REQ-07', 'supply_drop');
        end
    end

    methods (Test, TestTags = {'REQ-08'})
        function matchesPythonReference(tc, scenario)
            tc.check('REQ-08', scenario);
        end
    end

    methods (Access = private)
        function check(tc, id, scenario)
            s = run_scenario(scenario, tc.Model);
            [ok, msg] = evaluate_requirement(id, s, scenario);
            record_measurement(id, scenario, ok, msg);
            tc.log(1, sprintf('%s (%s): %s', id, scenario, msg));
            tc.verifyTrue(ok, sprintf('%s (%s): %s', id, scenario, msg));
        end
    end
end
