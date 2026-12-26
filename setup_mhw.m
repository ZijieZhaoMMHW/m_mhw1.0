function setup_mhw
%SETUP_MHW Add m_mhw and the examples to the MATLAB path.
% Firstly, run setup_mhw from the folder containing this file.
% Then have a look at quick_start or an_example.

root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'m_mhw'),fullfile(root,'examples'),'-begin');
end
