%% Choose @detect for pure MATLAB or @detect_mex after build_mhw_mex.
detector = @detect;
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
