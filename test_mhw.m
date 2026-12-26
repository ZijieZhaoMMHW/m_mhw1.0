function test_mhw(includeMex)
%TEST_MHW Validate the toolbox against m_mhw 1341beb7f2a9.
% test_mhw() requires only MATLAB and the Statistics and Machine Learning
% Toolbox. test_mhw(true) also verifies the two eight-thread MEX entry points.
if nargin<1, includeMex = false; end
root = fileparts(mfilename('fullpath'));
oldPath = path;
restore = onCleanup(@()path(oldPath));
addpath(root,fullfile(root,'testing'),'-begin');
assert(strcmp(which('detect'),fullfile(root,'detect.m')), ...
       'Switch to the intended toolbox root before testing.');
test_detection();
if includeMex, test_engine(); end
test_tasman(includeMex);
end
