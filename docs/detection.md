# Detection guide

Firstly, run [setup_mhw](../setup_mhw.m) from the toolbox root. This adds the [MATLAB functions](../m_mhw) and [examples](../examples) to the path for this session.

If you have used [`v1.0-legacy`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) before, check `which detect -all` after running `setup_mhw`. The updated function is in [m_mhw](../m_mhw). The earlier version has `detect.m` in the toolbox root.

## Inputs and outputs

```matlab
[E,C,Q,A,K,B] = detect(temp,time,cli_start,cli_end,mhw_start,mhw_end);
```

Replace `detect` with `detect_cpu`, `detectc` or `detectc_cpu` to change the implementation or event output format. For daily intensity alone, use [`detects` or `detects_cpu`](#daily-intensity-without-an-event-table). All six functions share the [MATLAB interface](../m_mhw/private/mhw_detect_core.m). The compiled functions run the [native detector](../m_mhw/src/mhw_engine_cpu.cpp).

- `temp` has dimensions x × y × day. For a single site use `reshape(sst,1,1,[])`. Use NaN for missing values.
- `time` is a contiguous sequence of daily MATLAB serial dates. Each date has one temperature slice. Keep a NaN slice for a missing day.
- The two inclusive date pairs specify the climatology and detection periods. Use `datenum(year,month,day)` for each date. Detection must fall inside the supplied record.

| Output | Contents |
|---|---|
| E | One row per event ordered by x, y and onset. The cell interfaces give an x × y grid of numeric matrices, with empty cells where there are no events. |
| C | Mean climatology, x × y × 366, aligned to a leap year. |
| Q | Threshold on the same 366-day calendar. |
| A | SST minus C on event days, including joined intervals. Non-event days and missing SST have NaN. |
| K | Maximum event category repeated across the entire event, including gaps. Other days have NaN. |
| B | Reusable baseline containing C, Q and settings. |

A table with no events still has the ten columns below. Cell matrices use the same column order.

| Column | Meaning |
|---|---|
| mhw_onset, mhw_end | Inclusive dates as numeric YYYYMMDD |
| mhw_dur | Duration including merged gaps, in days |
| int_max | Highest anomaly for heatwaves or lowest for cold spells |
| int_mean | Mean event anomaly |
| int_var | Historical name for sample standard deviation, using the same normalization as MATLAB std |
| int_cum | Sum of event anomalies in temperature × days |
| xloc, yloc | One-based spatial indices in the supplied array |
| category | Maximum event category capped at 4 |

## Daily intensity without an event table

Here we use [`detects`](../m_mhw/detects.m) or [`detects_cpu`](../m_mhw/detects_cpu.m) to calculate `mhw_ts` directly. Both apply the same thresholds, minimum duration and gap joining as `detect`. Neither builds an event catalogue or calculates peak, mean, standard deviation or cumulative intensity for each event.

```matlab
[sst,t,dates] = mhw_sample();
detector = @detects;       % Pure MATLAB
% detector = @detects_cpu; % CPU (C++), up to eight threads
mhw_ts = detector(sst,t,dates{:});
mcs_ts = detector(sst,t,dates{:},'Event','MCS','Threshold',0.1);
```

The single output is `A` in the table above. It has one slice per day from `mhw_start` to `mhw_end`. A joined gap includes the actual SST anomaly, which may be zero. Missing temperatures and days outside events remain NaN. With `'Event','both'`, use `mhw_ts(:,:,:,1)` for MHWs and `mhw_ts(:,:,:,2)` for MCSs.

For the original output order, request more than one output.

```matlab
[~,mclim,m90,mhw_ts,category_ts,B] = detector(sst,t,dates{:});
mhw_ts7 = detector(sst,t,dates{:},'Baseline',B,'minDuration',7);
```

The first output is then empty. Outputs two through six follow `detect`. A single output saves memory by omitting the full climatology, threshold and category grids. With up to four outputs we skip the category calculation. As in the original `detects`, `'smoothPercentileWidth',0` disables smoothing and is equivalent to a width of one.

If you used the earlier `detects.m`, note one change to the optional fifth output. It previously left cold spell categories empty (all NaN) and allowed MHW categories above 4. Here `category_ts` follows `detect` for both MHWs and MCSs, with a maximum of 4. This change does not affect `mhw_ts`.

## Detection settings

| Option | Default | Effect |
|---|---|---|
| Event | MHW | MHW uses ≥ Q. MCS uses ≤ Q. Both computes each independently. |
| Threshold | 0.9 | Supply 0.1 explicitly for MCS. For both, the default pair is [0.90 0.10], high first. |
| WindowHalfWidth | 5 | Each calendar day samples up to five days on either side in each baseline year. |
| smoothPercentileWidth | 31 | Circular moving mean for C and Q. |
| minDuration | 5 | Keep runs of at least this many consecutive days before joining. |
| maxGap | 2 | Join qualifying runs separated by at most this many days. |
| ClimTemp, ClimTime | temp, time | Optional independent baseline on the same spatial grid. |
| percentile | matlab | Type 5. Both engines also accept python for Type 7 interpolation. This changes the quantile rule only. |
| BlockSize | 1024 | Maximum number of sites processed at once. The CPU version may use smaller tiles. |
| NumThreads | 8 | CPU version only. Maximum number of C++ threads, including the calling thread. Use an integer from 1 to 8. |
| Baseline | empty | Pass B to reuse precomputed C and Q. |

Only calendar-day centres inside the reference period contribute. Samples near the boundaries can come from adjacent dates outside the reference period if available. Missing boundary data are padded with NaN. February 29 is interpolated between February 28 and March 1 before smoothing. A missing sample breaks an exceedance run. If a gap containing NaN is subsequently joined, the historical mean, standard deviation and sum propagate that NaN. With minDuration set to 1, the historical detector skips a new isolated run beginning on the final day. Both implementations preserve this convention.

## Shared baseline and joint detection

```matlab
[sst,t,dates] = mhw_sample();
[E,C,Q,A,K,B] = detect(sst,t,dates{:},'Event','both');
warm = E.MHW;
cold = E.MCS;
p90 = Q(:,:,:,1);
p10 = Q(:,:,:,2);
longer = detect(sst,t,dates{:},'Event','both','Baseline',B,'minDuration',7);
```

In joint mode only C is shared. Q, A and K use a fourth dimension with warm first and cold second. This keeps each tail separate even within merged gaps.

The cache checks grid dimensions, baseline dates, event mode, probabilities, window and smoothing widths, and percentile method. Confirm that the source temperatures (including the boundary samples), preprocessing and coordinate order are unchanged before reusing B. Omit ClimTemp and ClimTime when supplying B. The detection dates, minDuration, maxGap and BlockSize may change. A cache hit skips quantile computation entirely.

Requesting B as output six materialises the daily arrays as well. BlockSize limits temporary work, while the input and requested full results must fit in memory. For large files, read one spatial slice at a time across the full time axis and adjust xloc and yloc by the tile offsets. Splitting by year can break events across New Year.

## Running several jobs

For a complete [global OISST example on UCI HPC3](../examples/global_mhw_hpc/README.md), see how we [submit the jobs](../examples/global_mhw_hpc/submit_jobs.sh), [detect MHWs](../examples/global_mhw_hpc/global_mhw.m) and [combine the results](../examples/global_mhw_hpc/merge_results.m). We use the same 1982–2012 baseline throughout the global grid.

Here we split the grid into spatial blocks and use one CPU for each job. Each grid point has its complete daily temperature record. We use the same climatology and detection periods for all the jobs.

```matlab
[sst,t,dates] = mhw_sample();
temp = sst(:,1:4,:);   % Here we use the first four rows of latitude
mhw_ts = detects_cpu(temp,t,dates{:},'NumThreads',1);
```

For large NetCDF files we could read just the grid points assigned to each job and save the results in separate files. On a cluster, compile the CPU version once for the target platform before submitting the jobs. Start MATLAB with `-singleCompThread` for a one-CPU job and pass `'NumThreads',1` to each CPU call. The MATLAB setting controls MATLAB computations. The CPU version manages its own C++ threads and does not read the PBS or Slurm allocation.

The maximum number of workers is the smallest of `NumThreads`, `BlockSize` and the number of grid points. With one thread the caller does all the work. There is no need to reduce `BlockSize` or recompile when changing the thread count. Here we reuse the same baseline with different thread counts on a machine with eight CPUs available.

```matlab
[MHW,~,~,~,~,B] = detect_cpu(temp,t,dates{:},'NumThreads',1);
MHW8 = detect_cpu(temp,t,dates{:},'Baseline',B,'NumThreads',8);
assert(isequaln(MHW,MHW8))
```

`detectc_cpu` accepts the same option for cell output. Omit `NumThreads` when calling the pure MATLAB functions.

## Comparing the results

Do we get the same events? Here we compare the two tables for a single tail.

```matlab
[sst,t,dates] = mhw_sample();
E = detect(sst,t,dates{:});
E8 = detect_cpu(sst,t,dates{:});
[same,delta] = mhw_event_match(E,E8);
assert(same)
disp(delta)
disp(isequaln(E,E8))
```

[`mhw_event_match`](../m_mhw/mhw_event_match.m) compares two tables or two cell arrays in the same order. For joint detection, compare `.MHW` and `.MCS` separately. The dates, durations, grid indices, categories and locations of missing values must agree exactly. The four entries of `delta` are the largest absolute differences in `int_max`, `int_mean`, `int_var` and `int_cum`. We allow up to 10⁻¹² °C for the first three and 10⁻¹¹ °C·days for the last. A different event or cell layout fails the comparison.

Use `isequaln` to check exact equality, as we do when changing the C++ thread count. With MATLAB R2024b on UCI HPC3, the Tasmanian example had small differences in mean, standard deviation and cumulative intensity. Peak intensity, climatology, thresholds, daily intensity and daily categories agreed exactly.

In the synthetic tests with missing values or a wide sampling window, the last decimal places of the climatology and anomalies can also differ with the order of summation. Here we [check these two fields](../testing/private/check_anomaly.m) to within 10⁻¹² °C. We still require identical thresholds, categories and locations of missing values. The [NetCDF comparison](../testing/netcdf/README.md) records exact equality for each output.

## Build and validate

From the repository root, use `which detect -all` to identify other toolbox copies on the path. The first result should be [m_mhw/detect.m](../m_mhw/detect.m). Here we also add the [testing folder](../testing) to compare with the original reference functions.

```matlab
setup_mhw
which detect -all
addpath('testing','-end')
test_mhw()
```

For the CPU version, configure a MATLAB C++ compiler with C++11 support. The default build uses the R2018a API.

```matlab
setup_mhw
mex -setup C++
build_mhw_cpu
addpath('testing','-end')
test_mhw(true)
```

On Intel MATLAB for macOS, including R2020a under Rosetta, Apple Command Line Tools can compile directly with `build_mhw_cpu('clang')`. Rebuild on each target platform. The generated `mhw_engine_cpu` binary lives in [m_mhw/private](../m_mhw/private) and is excluded from version control. Rebuild it whenever the C++ source changes.

### Native execution

The [C++ detector](../m_mhw/src/mhw_engine_cpu.cpp) builds the baseline windows once. Up to eight workers, including the calling thread, gather neighboring spatial cells into contiguous time series. A worker owns the whole series for each assigned cell. It selects percentile ranks, interpolates February 29, applies a circular moving mean, joins qualifying runs, and computes the event statistics and requested grids. The caller assembles events in stable x, y, onset order. Only the caller uses the MATLAB API. Temporary time-series buffers span at most eight cells per worker, subject to BlockSize. Inputs, final outputs and event records still need to fit in RAM.

Use double baseline observations and probabilities for the CPU version. Use pure MATLAB for single-precision baselines. Both engines accept `'percentile','python'` for Type 7 interpolation. This setting retains the inclusive threshold comparison and the toolbox calendar rules. It does not request all conventions of another package. A cache constructed by either engine can be passed to the other with the same settings.

The native interpolation, moving mean and event reductions follow the operation order tested against MATLAB R2020a Update 8. Floating-point reductions may differ across MATLAB versions and compiler settings. Run `test_mhw(true)` after building for another platform. Avoid unsafe floating-point optimizations such as fast-math, which can change NaN handling and threshold ties.

[Engine tests](../testing/test_engine.m) check all three CPU functions with 1 to 8 threads, both percentile modes, alternate climatologies, short records, threshold ties, merged gaps, all-missing series, joint MHW/MCS detection, output selection and cache exchange. [Daily intensity tests](../testing/test_series.m) check the single output and the original output order. [NetCDF tests](../testing/netcdf/README.md) compare all three output formats at 1 and 8 threads with pure MATLAB.

[Full-data tests](../testing/test_tasman.m) compare each implementation against the frozen table and cell functions from [`v1.0-legacy`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy), commit [1341beb](https://github.com/ZijieZhaoMMHW/m_mhw1.0/commit/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c). [Synthetic tests](../testing/test_detection.m) cover leap days, equality at thresholds, joined gaps, missing values, both percentile conventions, cache reuse and invalid inputs. Use the [timing example](../examples/mhw_efficiency.md) to measure performance on your system.
