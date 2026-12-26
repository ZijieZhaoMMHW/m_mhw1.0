# Detection guide

## Inputs and outputs

```matlab
[E,C,Q,A,K,B] = detect(temp,time,cli_start,cli_end,mhw_start,mhw_end);
```

Replace `detect` with `detect_mex`, `detectc` or `detectc_mex` to change the implementation or output format. All four use the [same event calculations](../private/mhw_detect_core.m).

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
| int_var | Historical name for sample standard deviation, computed with MATLAB std |
| int_cum | Sum of event anomalies in temperature × days |
| xloc, yloc | One-based spatial indices in the supplied array |
| category | Maximum event category capped at 4 |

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
| percentile | matlab | Type 5. Pure MATLAB also accepts python for Type 7 interpolation. This changes the quantile rule only. |
| BlockSize | 1024 | Maximum number of spatial cells per computation block. |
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

Only the requested leading outputs are allocated. Requesting B as output six materialises the daily arrays as well. BlockSize limits temporary work, while the input and requested full results must fit in memory. For large files, read one spatial slice at a time across the full time axis and adjust xloc and yloc by the tile offsets. Splitting by year can break events across New Year.

## Build and validate

Use the repository root as the current directory. Run `which detect -all` to identify other toolbox copies on the path. Use `test_mhw()` for the pure MATLAB path, including the original reference functions in the testing folder.

For the MEX version, configure a MATLAB C++ compiler with C++11 support. The default build uses the R2018a API.

```matlab
mex -setup C++
build_mhw_mex
test_mhw(true)
```

On Intel MATLAB for macOS, including R2020a under Rosetta, Apple Command Line Tools can compile directly with `build_mhw_mex('clang')`. Rebuild on each target platform. The generated file lives in private/ and is excluded from version control. The [C++ module](../src/mhw_quantile_mex.cpp) assigns up to eight workers to the active cells in one block. It uses rank selection for one or two quantiles. All calls to the MATLAB API stay on the main thread.

The accelerated path expects double baseline observations and probabilities with the MATLAB percentile rule. Select the pure MATLAB entry points for single-precision climatologies or Python percentiles. For an external baseline the cell interface now uses ClimTime for padding, matching the table interface. For Type 7 a single remaining valid sample is returned directly.

[Full-data tests](../testing/test_tasman.m) compare each implementation against the frozen table and cell functions at [1341beb](https://github.com/ZijieZhaoMMHW/m_mhw1.0/commit/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c). [Synthetic tests](../testing/test_detection.m) cover leap days, equality at thresholds, joined gaps, missing values, both percentile conventions, cache reuse and invalid inputs. Use the [timing example](../examples/mhw_efficiency.md) to measure performance on your system.
