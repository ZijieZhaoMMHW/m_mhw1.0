function varargout = detects_cpu(varargin)
%DETECTS_CPU Calculate daily MHW or MCS intensity on up to eight C++ threads.
%   mhw_ts = detects_cpu(temp,time,cli_start,cli_end,mhw_start,mhw_end)
%   [~,mclim,m90,mhw_ts,category_ts,B] = detects_cpu(temp,time,cli_start, ...
%       cli_end,mhw_start,mhw_end,Name,Value,...)
%
%   Run build_mhw_mex first. Use double baseline data and probabilities.
%   'NumThreads' sets the maximum number of C++ threads (1 to 8, default 8).
%   For a single CPU per job use 'NumThreads',1.
%   No Parallel Computing Toolbox is required. The C++ detector writes
%   the daily anomalies directly, without an event table or intensity
%   statistics. Other days and missing observations are NaN.
%
%   As in detects, one output returns mhw_ts alone. With two or more
%   outputs the first is empty and the fourth is mhw_ts. The optional
%   fifth output follows detect_cpu for both MHWs and MCSs (maximum
%   category capped at 4). The sixth is a reusable baseline.
%
%   Use the same settings as for detect_cpu, including 'Baseline',
%   'percentile','python' and 'Event','both' (warm first, cold second
%   along dimension four). For MCSs use 'Event','MCS','Threshold',0.1.
%   See also DETECTS, DETECT_CPU, DETECTC_CPU, BUILD_MHW_MEX.
[varargout{1:nargout}] = mhw_detect_core('series',8,varargin{:});
end
