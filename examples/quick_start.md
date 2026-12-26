A quick start with **`m_mhw`**
==================================================================

Here we use NOAA OI SST data off eastern Tasmania to detect marine heatwaves (MHWs) and marine cold spells (MCSs). Firstly, [download the toolbox](https://github.com/ZijieZhaoMMHW/m_mhw1.0/archive/refs/heads/master.zip), unzip it and start MATLAB in the folder containing [setup_mhw.m](../setup_mhw.m).

If you have an earlier copy of the toolbox, see [how to keep both versions](../README.md#using-the-earlier-version).

Choosing the detection method
-------------

Here we use pure MATLAB in [quick_start.m](quick_start.m). If you would like to use the CPU version, run [build_mhw_cpu](../README.md#build-and-verify-the-cpu-version) once, comment out the `@detect` line and uncomment the `@detect_cpu` line. The following steps are the same.

```matlab
setup_mhw
detector = @detect;       % Pure MATLAB
% detector = @detect_cpu; % CPU (C++), up to eight threads
```

Detecting MHWs and MCSs
-------------

Here we detect MHWs and MCSs during 1993-2016 based on climatologies during 1982-2005.

```matlab
[sst,t,dates] = mhw_sample();
[events,clim,threshold] = detector(sst,t,dates{:},'Event','both');
disp([height(events.MHW), height(events.MCS)])
disp(events.MHW(1:5,:))
```

We could see that there are 70,097 MHWs and 34,414 MCSs. The 90th and 10th percentiles are stored in `threshold(:,:,:,1)` and `threshold(:,:,:,2)`, respectively. If we only want to detect MCSs, we could also do the following.

```matlab
MCS = detector(sst,t,dates{:},'Event','MCS','Threshold',0.1);
```

Changing the minimum duration
-------------

Let’s have a look at grid (1,2). How many MHWs would we detect if we change the minimum duration from 5 days to 7 days?

```matlab
site = sst(1,2,:);
[E,C,Q,A,K,B] = detector(site,t,dates{:});
E7 = detector(site,t,dates{:},'Baseline',B,'minDuration',7);
disp([height(E),height(E7)])
```

Here we get 72 and 51 MHWs, respectively. We use the sixth output `B` so that we do not need to calculate the climatology and threshold again. See [reusing the baseline](../docs/detection.md#shared-baseline-and-joint-detection) for details.

Comparing the two methods
-------------

After compiling the CPU version, we could also call the two functions directly and compare the resultant tables.

```matlab
MHW = detect(sst,t,dates{:});
MHW_cpu = detect_cpu(sst,t,dates{:});
MHW_cpu1 = detect_cpu(sst,t,dates{:},'NumThreads',1);
assert(mhw_event_match(MHW,MHW_cpu))
assert(isequaln(MHW_cpu,MHW_cpu1))
```

Here we get exactly the same table using one thread and the default of eight threads. When comparing pure MATLAB with the CPU version, [`mhw_event_match`](../docs/detection.md#comparing-the-results) allows for rounding in the intensity statistics. We could also set [`NumThreads`](../docs/detection.md#running-several-jobs) in `detectc_cpu` and `detects_cpu`. All three `_cpu` functions accept [`'percentile','python'`](../README.md#percentile-options). Here we use the default MATLAB percentile. Let’s have a look at [how to visualize these events](an_example.md).
