function test_mhw(includeMex)
%TEST_MHW Validate the toolbox against m_mhw 1341beb7f2a9.
% test_mhw() requires only MATLAB and the Statistics and Machine Learning
% Toolbox. test_mhw(true) also checks all three MEX functions with 1 to 8 threads.
if nargin<1, includeMex = false; end
root = fileparts(fileparts(mfilename('fullpath')));
core = fullfile(root,'m_mhw');
oldPath = path;
restore = onCleanup(@()path(oldPath));
addpath(core,fullfile(root,'testing'),'-begin');
assert(strcmp(which('detect'),fullfile(core,'detect.m')) && ...
       strcmp(which('detects'),fullfile(core,'detects.m')), ...
       'Switch to the intended toolbox root before testing.');
test_event_match();
test_detection();
test_series(includeMex);
if includeMex, test_engine(); end
test_tasman(includeMex);
end
