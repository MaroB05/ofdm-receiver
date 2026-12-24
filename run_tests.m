function run_tests(name)
%RUN_TESTS Run one test class, or every test, and raise an error on failure.
%   run_tests            runs everything in tests/
%   run_tests('tBits')   runs tests/tBits.m
setup_paths();
folder = fullfile(fileparts(mfilename('fullpath')),'tests');
if nargin > 0
    results = runtests(fullfile(folder,[char(name) '.m']));
else
    results = runtests(folder);
end
assertSuccess(results);
fprintf('%d tests passed\n', numel(results));
end
