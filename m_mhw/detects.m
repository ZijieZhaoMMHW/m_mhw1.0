function varargout = detects(varargin)
%DETECTS Calculate daily MHW or MCS intensity with pure MATLAB.
%   mhw_ts = detects(temp,time,cli_start,cli_end,mhw_start,mhw_end)
%   [~,mclim,m90,mhw_ts,category_ts,B] = detects(temp,time,cli_start, ...
%       cli_end,mhw_start,mhw_end,Name,Value,...)
%
%   mhw_ts is temperature minus climatology on qualifying days, including
%   joined gaps. Other days and missing observations are NaN. Only runs
%   satisfying minDuration are joined across gaps of up to maxGap days.
%   No event table or intensity statistics are calculated.
%
%   With two or more outputs the first is empty, as in the original
%   detects. The fifth output follows detect for both MHWs and MCSs
%   (maximum category capped at 4). The sixth is a reusable baseline.
%   Use one output to omit the full climatology and threshold grids.
%
%   Inputs and settings are the same as for detect, including 'Baseline',
%   'percentile','python' and 'Event','both' (warm first, cold second
%   along dimension four). For MCSs use 'Event','MCS','Threshold',0.1.
%   See also DETECTS_MEX, DETECT, DETECTC, MHW_SAMPLE.
[varargout{1:nargout}] = mhw_detect_core('series',0,varargin{:});
end
