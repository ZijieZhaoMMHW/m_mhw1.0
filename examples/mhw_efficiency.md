# Compare pure MATLAB with the CPU version

Firstly, run [setup_mhw](../setup_mhw.m) from the toolbox root. The [benchmark](mhw_efficiency.m) loads daily SST off eastern Tasmania from 1982 through 2016. It uses the 1982–2005 climatology and detects events in 1993–2016. No mapping package is needed.

```matlab
setup_mhw
timings = mhw_efficiency();       % Pure MATLAB, detect and detectc
```

To include `detect_cpu` and `detectc_cpu`, [compile once](../README.md#build-and-verify-the-cpu-version) and run the comparison. Set the optional second argument to change the number of repeats.

```matlab
timings = mhw_efficiency(true);   % Six configurations, five timed runs each
```

The columns `detect_cpu` and `detectc_cpu` use eight threads. The two additional columns `detect_cpu_1` and `detectc_cpu_1` use one thread. This example runs both settings in the same MATLAB session, so please allow eight CPUs for the full comparison.

Each function receives the same SST and returns all five scientific outputs. The first call per configuration warms up MATLAB and checks the result. The benchmark rotates function order and reports medians over five measured runs. Data loading and validation are outside the timer. Report the MATLAB version and platform with timings.

The [daily intensity functions](../docs/detection.md#daily-intensity-without-an-event-table) skip the event catalogue and its statistics, so we exclude them from both timing comparisons.

## Choose the output format

Use the event table for filtering, plotting or downstream analysis. Use the cell array for direct access to the events at a particular grid point.

```matlab
[sst,t,dates] = mhw_sample();
E = detect(sst,t,dates{:});
G = detectc(sst,t,dates{:});
local = E(E.xloc==1 & E.yloc==1,:);
assert(isequaln(table2array(local),G{1,1}))
assert(height(E)==70097)
```

After compiling the CPU version, compare both layouts with their pure MATLAB equivalents. The native table writer emits rows in the same order. The timing example reports any [rounding differences in intensity](../docs/detection.md#comparing-the-results) during the warm-up. The two C++ thread settings should give exactly the same results.

```matlab
E_cpu = detect_cpu(sst,t,dates{:});
G_cpu = detectc_cpu(sst,t,dates{:});
assert(mhw_event_match(E_cpu,E) && mhw_event_match(G_cpu,G))
E1 = detect_cpu(sst,t,dates{:},'NumThreads',1);
G1 = detectc_cpu(sst,t,dates{:},'NumThreads',1);
assert(isequaln(E1,E_cpu) && isequaln(G1,G_cpu))
```

Timing depends on the grid, event count and output size. For a [single CPU per job](../docs/detection.md#running-several-jobs), start MATLAB with `-singleCompThread` and use `'NumThreads',1` in each CPU call.

## Compare warm and cold events

```matlab
detector = @detect;       % Pure MATLAB (default)
% detector = @detect_cpu; % CPU (C++), up to eight threads
events = detector(sst,t,dates{:},'Event','both');
disp([height(events.MHW),height(events.MCS)])
```

Expected counts are 70,097 warm events and 34,414 cold spells. The shared calculation uses P90 and P10 from the same sample windows. Requesting only events omits the full daily output grids. For detailed numerical checks against the previous release, see [how to run the tests](../README.md#build-and-verify-the-cpu-version).

## NetCDF comparison

The [same-file benchmark](../testing/netcdf/README.md) measures reading SST through producing events. The in-memory example above also produces daily fields. Its timer excludes file I/O. See the [ranked NetCDF results](../testing/netcdf/results/summary.csv) for event-only timings and the [earlier in-memory results](../testing/tasman_benchmark.csv) for the two pure MATLAB functions.
