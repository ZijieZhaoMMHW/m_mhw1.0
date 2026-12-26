%% Choose the detection method
% Here we use pure MATLAB by default. To use the CPU version, run build_mhw_cpu
% once, comment out the first line below and uncomment the second one.
detector = @detect;       % Pure MATLAB
% detector = @detect_cpu; % CPU (C++), up to eight threads

[sst,t,dates] = mhw_sample();

%% One baseline, two event tables and two sets of thresholds
[events,clim,threshold] = detector(sst,t,dates{:},'Event','both');
disp([height(events.MHW), height(events.MCS)])
disp(events.MHW(1:5,:))
assert(height(events.MHW)==70097 && height(events.MCS)==34414)

%% Reuse a local baseline to compare minimum durations
site = sst(1,2,:);
[E,C,Q,A,K,B] = detector(site,t,dates{:});
E7 = detector(site,t,dates{:},'Baseline',B,'minDuration',7);
disp([height(E),height(E7)])
