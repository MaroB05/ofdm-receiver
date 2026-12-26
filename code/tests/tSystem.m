classdef tSystem < matlab.unittest.TestCase
    % The brief's system tests (section 5.1) with the limits in run_system_tests.
    methods (Test)
        function testAllCases(t)
            T = run_system_tests(100);
            for k = 1:numel(T), t.verifyTrue(T(k).pass, T(k).name); end
        end
    end
end
