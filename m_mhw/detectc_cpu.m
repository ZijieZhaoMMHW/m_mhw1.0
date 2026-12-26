function varargout = detectc_cpu(varargin)
%DETECTC_CPU Detect marine heatwaves or cold spells with the C++ detector.
%   [E,C,Q,A,K,B] = detectc_cpu(X,T,C0,C1,D0,D1,Name,Value,...)
%   E is a per-grid cell array. Each nonempty cell has ten numeric columns.
%   Run build_mhw_cpu first. Use double baseline data and probabilities.
%   'NumThreads' sets the maximum number of C++ threads (1 to 8, default 8).
%   For a single CPU per job use 'NumThreads',1.
%   Both 'matlab' and 'python' percentile rules are available.
%   No Parallel Computing Toolbox is required.
%   X is [nx ny nt] daily temperature. T is a contiguous datenum vector.
%   C0,C1 are inclusive baseline dates and D0,D1 are inclusive detection dates.
%   All dates are datenums. Use NaN slices for missing days.
%
%   'Event','MHW' (default) uses >= and 'Threshold',0.9 by default.
%   For cold spells use 'Event','MCS','Threshold',0.1 (<=).
%   'Event','both' shares C. E.MHW and E.MCS hold the two event lists.
%   Q, A and K then have a fourth dimension (1 warm, 2 cold).
%   Use 'Threshold',[0.90 0.10] to specify both probabilities.
%
%   C and Q have 366 calendar days. A contains daily anomalies on event
%   days and K repeats the maximum category across each event. Other
%   days are NaN. The historical int_var column is the sample std.
%   The optional sixth output B can be reused with 'Baseline',B when
%   baseline data, grid order and settings are unchanged.
%
%   Other defaults: WindowHalfWidth 5, smoothPercentileWidth 31,
%   minDuration 5, maxGap 2 and BlockSize 1024. ClimTemp and ClimTime
%   default to X and T. Request only E to omit full daily outputs.
%   See also DETECT, DETECT_CPU, DETECTC, DETECTS, DETECTS_CPU, BUILD_MHW_CPU.
[varargout{1:nargout}] = mhw_detect_core('cell',8,varargin{:});
end
