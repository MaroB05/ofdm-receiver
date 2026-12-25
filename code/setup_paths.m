function setup_paths()
%SETUP_PATHS Add the project's source and test folders to the MATLAB path.
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root,'config'), fullfile(root,'tx'), ...
    fullfile(root,'channel'), fullfile(root,'rx'), fullfile(root,'system'), fullfile(root,'tests'), fullfile(root,'tests','helpers'));
end
