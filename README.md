<img src="figures/m_mhw_logo.png" align="right" width="96" alt="m_mhw logo">

# m_mhw

[![DOI](https://joss.theoj.org/papers/10.21105/joss.01124/status.svg)](https://doi.org/10.21105/joss.01124) [![Latest release](https://img.shields.io/github/v/release/ZijieZhaoMMHW/m_mhw1.0)](https://github.com/ZijieZhaoMMHW/m_mhw1.0/releases/latest) [![MATLAB File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://www.mathworks.com/matlabcentral/fileexchange/185672-m_mhw-marine-heatwaves-and-marine-cold-spells)

> *This update to `m_mhw` was largely inspired by [heatwave3](https://github.com/robwschlegel/heatwave3) ([@robwschlegel](https://github.com/robwschlegel)) and [marine-extremes](https://github.com/Radianjayjay/marine-extremes) ([@Radianjayjay](https://github.com/Radianjayjay)). Thanks!!!*
>
> **What’s new in `m_mhw`?**
>
> - We sped up the **pure MATLAB** functions and added [**CPU** versions in C++](#choose-a-version) with [1 to 8 threads](#choosing-the-number-of-threads) (default 8).
> - Both versions support [MATLAB and Python percentiles](#percentile-options). We can now [detect MHWs and MCSs in one call](docs/detection.md#shared-baseline-and-joint-detection) and reuse the climatology and thresholds.
> - Only need `mhw_ts`? Use [**`detects`** or **`detects_cpu`**](#daily-intensity-without-an-event-table) to return daily intensity without computing event statistics.
> - In our [global OISST example on UCI HPC3](#global-marine-heatwave-detection-on-uci-hpc3), we detected **65,769,177 MHWs** in 42 years of daily SST. With 64 CPUs and prepared spatial blocks, **`detect_cpu`** took **88–115 s** across two runs and two ways of sharing the CPUs.

Detect marine heatwaves (MHWs) and marine cold spells (MCSs) in daily temperature records, from one site to a spatial grid. Both versions use the same calendar, event definitions and output formats.

[Download ZIP](https://github.com/ZijieZhaoMMHW/m_mhw1.0/archive/refs/heads/master.zip) · [Quick start](examples/quick_start.md) · **[Wiki](https://github.com/ZijieZhaoMMHW/m_mhw1.0/wiki)** · [Examples](#examples-and-analysis) · [Global OISST on HPC3](#global-marine-heatwave-detection-on-uci-hpc3) · [Detection options and outputs](docs/detection.md) · [Percentile options](#percentile-options) · [Performance and accuracy](#performance-and-accuracy) · [Change history](docs/Changing_History.md) · [Earlier version](#using-the-earlier-version)

Here we detected **70,097 MHWs** off eastern Tasmania with **`detect_cpu`** and eight threads. It took **0.0792 s** with the SST in memory and **0.1192 s** including the NetCDF read. With the same Type 5 percentile and including the read, this was **4.73×** as fast as pure MATLAB **`detect`** and **34.82×** as fast as the [original `detect`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy).

![Computation and total elapsed time for 28 configurations, in order of median time including NetCDF input. Dots show medians and lines span the middle 50% of 20 runs.](figures/netcdf_20_runs_preview.png)

[All 28 configurations](#performance-and-accuracy) · [Full-resolution figure](figures/netcdf_20_runs.png) · [560 timings](testing/netcdf/results/trials.csv) · [Event matches](testing/netcdf/results/matches.csv) · [Test environment](testing/netcdf/README.md#test-environment)

On **2 January 2027**, we ran the comparison on a MacBook Air with a 10-core Apple M4, 16 GiB of memory and macOS 15.3. We used the same NetCDF file on the internal SSD for all 941 ocean cells.

Each dot shows the median of **20 runs** after warm-up. The lines span the 25th to 75th percentiles. We included the required NetCDF writes for [heatwave3](https://github.com/robwschlegel/heatwave3). [How we timed and checked the results](testing/netcdf/README.md)

[m_mhw.jl](https://github.com/ZijieZhaoMMHW/m_mhw.jl) · [marine-extremes](https://github.com/Radianjayjay/marine-extremes) · [heatwave3](https://github.com/robwschlegel/heatwave3) · [m_mhw1.0 (v1.0-legacy)](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) · [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) · [heatwaveR](https://github.com/robwschlegel/heatwaveR)

## Choose a version

| Version | Event table | Events by grid cell | Daily intensity only | Requirements |
|---|---|---|---|---|
| Pure MATLAB | [`detect`](m_mhw/detect.m) | [`detectc`](m_mhw/detectc.m) | [`detects`](m_mhw/detects.m) | MATLAB, no compiler |
| CPU (MATLAB + C++) | [`detect_cpu`](m_mhw/detect_cpu.m) | [`detectc_cpu`](m_mhw/detectc_cpu.m) | [`detects_cpu`](m_mhw/detects_cpu.m) | Compile once. [1 to 8 threads](#choosing-the-number-of-threads), default 8 |

Firstly, start MATLAB in the folder containing [setup_mhw.m](setup_mhw.m) and run the two lines below. The [quick start](examples/quick_start.m) runs with pure MATLAB by default. It needs no compiler, mapping package or Parallel Computing Toolbox. Use the Statistics and Machine Learning Toolbox for MATLAB R2020a and the reference tests.

```matlab
setup_mhw
quick_start
```

Run `setup_mhw` once per MATLAB session. It adds [m_mhw](m_mhw) and [examples](examples) to the MATLAB path. You can then change to your own working folder and use `detect` as before.

The [sample SST](data) covers eastern Tasmania (147–155°E, 45–37°S) from 1982 to 2016. With a 1982–2005 baseline and detection over 1993–2016, `detect` and `detect_cpu` both return **70,097 heatwaves** and **34,414 cold spells**.

### Using the earlier version

Have you already used `m_mhw` in your work? We kept the toolbox as it was before this update under [`v1.0-legacy`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy). You can [download that version](https://github.com/ZijieZhaoMMHW/m_mhw1.0/archive/refs/tags/v1.0-legacy.zip) to reproduce your earlier results.

To update, start MATLAB in the new toolbox folder and run `setup_mhw`. If you have both versions, use `which detect -all` to check that [m_mhw/detect.m](m_mhw/detect.m) comes first. Keep the two versions in separate folders.

### Choose the detector in an example

Each of the seven local detection examples has one script. Leave one assignment active at the top and run the script from the beginning. For the CPU version, [build it once](#build-and-verify-the-cpu-version), then comment out the first assignment and uncomment the second. All subsequent calls use the selected function, including calls that reuse a baseline.

```matlab
detector = @detect;       % Pure MATLAB (default)
% detector = @detect_cpu; % CPU (C++), up to eight threads

[sst,t,dates] = mhw_sample();
[events,clim,threshold] = detector(sst,t,dates{:},'Event','both');
disp([height(events.MHW),height(events.MCS)])
```

The [quick start guide](examples/quick_start.md) shows direct calls, detection of cold spells and baseline reuse. For a cell array indexed by grid point, see the [table and cell example](examples/mhw_efficiency.md#choose-the-output-format).

### Daily intensity without an event table

What if we only need `mhw_ts`? Here we use `detects` or `detects_cpu`, as in the examples on [seasonality](examples/seasonality.md), [annual MHW days](examples/mhweof.md) and [annual cumulative intensity](examples/mhweof_int.md).

```matlab
[sst,t,dates] = mhw_sample();
detector = @detects;       % Pure MATLAB
% detector = @detects_cpu; % CPU (C++), up to eight threads
mhw_ts = detector(sst,t,dates{:});
```

This gives the fourth output of `detect` directly. We still apply `minDuration` and `maxGap`. We skip the event table and the intensity statistics for each event. The original call `[~,mclim,m90,mhw_ts] = detects(sst,t,dates{:})` also works. See the [daily outputs](docs/detection.md#daily-intensity-without-an-event-table) for details.

## Build and verify the CPU version

After downloading or updating the toolbox, run [`build_mhw_cpu`](m_mhw/build_mhw_cpu.m) once from the folder containing `setup_mhw.m`. This step requires a C++ compiler. The following check compares the two event tables using the same SST and settings.

```matlab
setup_mhw
build_mhw_cpu
[sst,t,dates] = mhw_sample();
MHW = detect(sst,t,dates{:});
E = detect_cpu(sst,t,dates{:});
[same,delta] = mhw_event_match(E,MHW);
assert(same)
disp(delta)
addpath('testing','-end')
test_mhw(true)
```

Do we get exactly the same MHWs? Here `delta` gives the largest absolute differences in peak, mean, standard deviation and cumulative intensity. We get four zeros on our Mac with MATLAB R2020a. On UCI HPC3 with R2024b, the same 70,097 MHWs agree in dates, locations, durations, peaks and categories. The largest difference in cumulative intensity is 7.96 × 10⁻¹³ °C·days. See [how we compare the results](docs/detection.md#comparing-the-results).

The C++ module computes the climatology, thresholds, circular smoothing, run detection, gap merging, statistics, categories and optional daily grids. MATLAB handles input checks, calendar conversion and public output formats. Use double baseline data and probabilities for the CPU version. Pure MATLAB also accepts single-precision data. Rebuild the CPU version whenever the C++ source changes.

With Intel MATLAB on macOS, `build_mhw_cpu('clang')` is an alternative using Apple Command Line Tools. Compiled files stay local. See the [build and validation notes](docs/detection.md#build-and-validate) for details.

To check pure MATLAB alone, run `setup_mhw`, `addpath('testing','-end')` and [`test_mhw()`](testing/test_mhw.m) from the toolbox root. Both test modes compare with the previous implementation kept under [testing/private](testing/private).

## Choosing the number of threads

All three `_cpu` functions use up to **8 threads** by default. What if we submit a large number of jobs to a supercomputer and request only one CPU per job? Here we set `'NumThreads',1` and choose the output we need.

```matlab
[sst,t,dates] = mhw_sample();
MHW = detect_cpu(sst,t,dates{:},'NumThreads',1);
MHW_cell = detectc_cpu(sst,t,dates{:},'NumThreads',1);
mhw_ts = detects_cpu(sst,t,dates{:},'NumThreads',1);
```

Use any integer from 1 to 8. We can change the number of threads between calls without recompiling. For a one-CPU job, start MATLAB with `-singleCompThread` as well. See [running several jobs](docs/detection.md#running-several-jobs) for spatial subsets and baseline reuse. In the [global example](examples/global_mhw_hpc/README.md) we compare 64 tasks using one CPU each with eight tasks using eight CPUs each.

## Percentile options

All six functions default to `'percentile','matlab'` (Type 5). Use `'percentile','python'` for the original toolbox's Type 7 interpolation. All three `_cpu` functions compute it [directly in C++](m_mhw/src/mhw_engine_cpu.cpp) without a Python installation.

```matlab
[sst,t,dates] = mhw_sample();
opts = {'percentile','python','Threshold',0.90};
[events,clim,p90] = detect_cpu(sst,t,dates{:},opts{:});
[byCell,~,p90cell] = detectc_cpu(sst,t,dates{:},opts{:});
assert(isequaln(p90,p90cell))
```

For cold spells use `'Event','MCS','Threshold',0.10,'percentile','python'`. For both tails use `'Event','both','percentile','python'` with the default pair `[0.90 0.10]`.

Type 7 linearly interpolates at the one-based position `1 + (n - 1) * p` among the `n` sorted, nonmissing samples. This option changes only how the threshold is calculated. Both rules include days exactly at the threshold (SST ≥ P90 for heatwaves and SST ≤ P10 for cold spells at the settings above).

On the Tasmanian grid, we [checked `detect_cpu` and `detectc_cpu` against the original MATLAB functions](testing/netcdf/results/type7_legacy.csv) with `'percentile','python'` at 1 and 8 threads. All five original outputs matched exactly for **70,777 heatwaves** and **34,751 cold spells**, including the full threshold fields and daily grids.

## Performance and accuracy

We used the same `tasman.nc` (32 × 32 grid points, 941 ocean cells, 12,784 days from 1982 to 2016). In each run we calculated the 1982–2005 climatology and threshold and detected MHWs in 1993–2016. We used P90, an 11-day sampling window, 31-day smoothing, a five-day minimum and a two-day maximum gap.

Here we compare **20 runs per configuration** after warm-up. The first time column starts with SST in memory. The second starts when we open the file. Both end with the event catalogue. We list the medians from fastest to slowest by total time. We exclude `detects` and `detects_cpu` since they skip the event statistics.

| Implementation | Percentile or mode | Compute (s) | With file I/O (s) | MHWs |
|---|---|---:|---:|---:|
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (8 threads) | Type 7 | 0.0780 | 0.1000 | 70,777 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (8 threads) | Type 5 | 0.0781 | 0.1004 | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detectc_cpu` (8 threads) | Type 5 | 0.0881 | 0.1101 | 70,097 |
| **MATLAB + C++ `detectc_cpu` (8 threads)** | Type 5 | **0.0773** | **0.1170** | 70,097 |
| **MATLAB + C++ `detect_cpu` (8 threads)** | Type 5 | **0.0792** | **0.1192** | 70,097 |
| **MATLAB + C++ `detect_cpu` (8 threads)** | Type 7 | **0.0803** | **0.1202** | 70,777 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (8 threads) | `m_mhw` | 0.1109 | 0.1479 | 70,097 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (8 threads) | `standard` | 0.1111 | 0.1481 | 70,777 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (1 thread) | `m_mhw` | 0.3166 | 0.3538 | 70,097 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (1 thread) | `standard` | 0.3205 | 0.3575 | 70,777 |
| [heatwave3](https://github.com/robwschlegel/heatwave3) (8 threads) | Gridded | 0.3074 | 0.3891 | 70,768 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect` | Type 5 | 0.4632 | 0.4854 | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (1 thread) | Type 5 | 0.4640 | 0.4860 | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect` | Type 7 | 0.4665 | 0.4883 | 70,777 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (1 thread) | Type 7 | 0.4662 | 0.4887 | 70,777 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detectc_cpu` (1 thread) | Type 5 | 0.4746 | 0.4964 | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detectc` | Type 5 | 0.4743 | 0.4964 | 70,097 |
| **MATLAB + C++ `detectc_cpu` (1 thread)** | Type 5 | **0.4764** | **0.5282** | 70,097 |
| **MATLAB + C++ `detect_cpu` (1 thread)** | Type 7 | **0.4795** | **0.5310** | 70,777 |
| **MATLAB + C++ `detect_cpu` (1 thread)** | Type 5 | **0.4802** | **0.5312** | 70,097 |
| **Pure MATLAB `detect`** | Type 5 | **0.5223** | **0.5633** | 70,097 |
| **Pure MATLAB `detectc`** | Type 5 | **0.5255** | **0.5699** | 70,097 |
| **Pure MATLAB `detect`** | Type 7 | **0.5920** | **0.6327** | 70,777 |
| [heatwave3](https://github.com/robwschlegel/heatwave3) (1 thread) | Gridded | 2.1348 | 2.1888 | 70,768 |
| [Original MATLAB](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) `detectc` | Type 5 | 3.9524 | 3.9917 | 70,097 |
| [Original MATLAB](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) `detect` | Type 5 | 4.1083 | 4.1505 | 70,097 |
| Oliver’s [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) | Per cell | 86.1181 | 86.2001 | 70,777 |
| [heatwaveR](https://github.com/robwschlegel/heatwaveR) | Per cell | 116.5360 | 116.6080 | 70,768 |

We timed the in-memory and file calls separately for [marine-extremes](https://github.com/Radianjayjay/marine-extremes) and [heatwave3](https://github.com/robwschlegel/heatwave3). For heatwave3 we used its C++ grid functions in memory. The file workflow includes writing the climatology and events. MATLAB R2020a and R 4.2.3 ran under Rosetta. Julia 1.12.3 and Python 3.12.16 ran natively.

[How we timed each method](testing/netcdf/README.md#measurement-and-validation) · [Summary and quartiles](testing/netcdf/results/ranking.csv) · [All 560 trials](testing/netcdf/results/trials.csv) · [Pairwise comparisons](testing/netcdf/results/matches.csv) · [Ten event fields](testing/netcdf/results/full10.csv)

### Agreement between catalogues

- For the same percentile rule, the MATLAB and Julia catalogues agreed exactly in [all ten event fields](testing/netcdf/results/full10.csv). We checked the original double-precision values before exporting them to CSV.
- Type 5 gave **70,097 MHWs** and Type 7 gave **70,777 MHWs**. The two catalogues shared **64,817** events with the same grid point, onset and end. [marine-extremes](https://github.com/Radianjayjay/marine-extremes) reproduced the Type 5 results with `m_mhw` and the Type 7 results with `standard` for dates, duration and category.
- With Type 7 we matched **all 70,777** events from Oliver’s [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) by grid point, dates, duration and category. The largest difference in peak intensity was below 2 × 10⁻¹⁴ °C.
- [heatwaveR](https://github.com/robwschlegel/heatwaveR) and [heatwave3](https://github.com/robwschlegel/heatwave3) agreed on **70,768 MHWs** by grid point, dates, duration and category. Of these, **70,394** matched Oliver’s results by grid point and dates. Among the matches, 48 categories differed and the largest difference in peak intensity was 0.00433 °C.

In a separate check on our Mac, pure MATLAB and the CPU version matched exactly on [all six outputs](testing/netcdf/results/full_outputs.csv) across 24 combinations of thread count, percentile rule, output layout and event selection. All 12 checks of `detects_cpu` also matched the daily outputs of `detect`.

### Independent checks on Python and R

Oliver’s [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) and [heatwaveR](https://github.com/robwschlegel/heatwaveR) processed the 941 ocean cells one at a time. Reading and preparing the input took **0.083 s** and **0.070 s**, respectively, less than 0.1% of the total time for either workflow. See the [separate calendar and classification checks](testing/netcdf/previous.md#python-and-r-diagnostics) for more details.

## Global marine heatwave detection on UCI HPC3

Here we detected **65,769,177 MHWs at 691,150 ocean grid points** using daily 0.25° OISST. We detected MHWs from **1982 to 2023** using **1982 to 2012** for the climatology and threshold. How long did this take with 64 CPUs?

| Function | Tasks × CPUs per task | First run (s) | Second run (s) | MHWs per run |
|---|---:|---:|---:|---:|
| **`detect_cpu`** (8 threads) | 8 × 8 | **95.932** | 115.010 | 65,769,177 |
| **`detect_cpu`** (1 thread) | 64 × 1 | 106.634 | **88.473** | 65,769,177 |
| **`detect`** | 64 × 1 | 113.122 | 121.607 | 65,769,177 |

All three runs matched by grid point, onset, end, duration, peak intensity and category. Both `detect_cpu` runs agreed exactly on all ten fields. Three intensity statistics differed slightly between pure MATLAB and the CPU version. The largest absolute difference in mean intensity was about 1.24 × 10⁻¹⁴ °C.

Which is faster on a supercomputer? Eight tasks with eight threads each were faster in the [first run](examples/global_mhw_hpc/results/timings.csv). In the [second run](examples/global_mhw_hpc/results/repeat/timings.csv), 64 tasks with one thread each were faster. Each run used one node. The times include MATLAB startup, reading the prepared blocks, detection and saving the events. Preparing the SST took another 249 s and 233 s, respectively. See [how we submitted the jobs, compared all ten fields and plotted the results](examples/global_mhw_hpc/README.md).

[![Global MHW frequency, duration, intensity and days from 1982 to 2023](figures/global_mhw.png)](examples/global_mhw_hpc/README.md)

## Examples and analysis

Start with the [detector selection](#choose-the-detector-in-an-example) in the first section of each local detection script. The timing example compares implementations in one run. The warming example uses an analytical model with a fixed threshold and needs no detector.

| Task | Walkthrough | MATLAB code |
|---|---|---|
| Choose a detector and reuse a baseline | [Quick start](examples/quick_start.md) | [quick_start.m](examples/quick_start.m) |
| Detect both tails and plot events | [Tasmania](examples/an_example.md) | [an_example.m](examples/an_example.m) |
| Compare the two versions | [Timing and validation](examples/mhw_efficiency.md) | [mhw_efficiency.m](examples/mhw_efficiency.m) |
| Detect global MHWs with Slurm | [Global OISST on UCI HPC3](examples/global_mhw_hpc/README.md) | [global_mhw.m](examples/global_mhw_hpc/global_mhw.m) |
| Assign events across year boundaries | [Annual attribution](examples/annual_attribution.md) | [annual_attribution.m](examples/annual_attribution.m) |
| Analyse seasonality | [Monthly and seasonal metrics](examples/seasonality.md) | [seasonality.m](examples/seasonality.m) |
| Analyse severity | [Event categories](examples/category_analysis.md) | [category_analysis.m](examples/category_analysis.m) |
| Compute EOFs of MHW days | [Annual days](examples/mhweof.md) | [mhweof.m](examples/mhweof.m) |
| Compute EOFs of cumulative intensity | [Cumulative intensity](examples/mhweof_int.md) | [mhweof_int.m](examples/mhweof_int.m) |
| Explore background warming | [Idealised pulses](examples/analytical_warming.md) | [analytical_warming.m](examples/analytical_warming.m) |

We ran all seven local detection examples with both versions in MATLAB R2020a. The event tables, daily series and results of the subsequent analyses agreed exactly. See [how to compare results on another MATLAB release](docs/detection.md#comparing-the-results).

The map sections use [M_Map](https://www.eoas.ubc.ca/~rich/map.html). Category maps also use cmocean. The category counts and some trend metrics use the Image Processing Toolbox. The trends and k-means analysis use the Statistics and Machine Learning Toolbox. You can run the detection sections before installing the mapping packages.

Use [event_line](m_mhw/event_line.m) for site plots, [composites](m_mhw/composites.m) for composites and [mhw_warming](m_mhw/mhw_warming.m) for idealised temperature pulses. [mean_and_trend](m_mhw/mean_and_trend.m) retains the historical aggregation method. Check the annual attribution rules before interpreting trends.

## Toolbox folders

- [m_mhw](m_mhw) contains the MATLAB functions, the [private functions](m_mhw/private) and the [C++ source](m_mhw/src).
- [examples](examples) contains the scripts and their corresponding tutorials. We use the sample SST files in [data](data) for the local examples and show the results in [figures](figures). The HPC3 example reads global daily OISST from shared storage.
- [docs](docs) contains the detection guide and change history. The regression tests and timing comparisons are in [testing](testing).

## Citation and licence

If you use `m_mhw` in your research, please cite our toolbox paper.

Zhao, Z., & Marin, M. (2019). [A MATLAB toolbox to detect and analyze marine heatwaves](https://doi.org/10.21105/joss.01124). *Journal of Open Source Software*, 4(33), 1124.

[GPL-3.0](LICENSE.txt) · [Contributing](docs/Contributing_to_mmhw.md) · [Code of conduct](docs/Code_of_Conduct.md) · [Earlier MATLAB, Python and R comparisons](testing/compare_M_R.md)

The toolbox follows Hobday et al. (2016) and Schlegel et al. (2017). Related implementations include [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) and [heatwaveR](https://github.com/robwschlegel/heatwaveR). The joint percentile and parallel selection design also draws on [marine-extremes](https://github.com/Radianjayjay/marine-extremes). The C++ module here is independent and requires no Python or Rust installation.

References
----------

Hobday, A.J. et al. (2016). A hierarchical approach to defining marine heatwaves, Progress in Oceanography, 141, pp. 227-238.

Schlegel, R. W., Oliver, E. C. J., Wernberg, T. W., Smit, A. J., 2017. Nearshore and offshore co-occurrences of marine heatwaves and cold-spells. Progress in Oceanography, 151, pp. 189-205.

Schlegel, R. W. and Smit, A. J, 2018. heatwaveR: A central algorithm for the detection of heatwaves and cold-spells. The Journal of Open Source Software, 3, p.821.

Oliver, E.C., Lago, V., Hobday, A.J., Holbrook, N.J., Ling, S.D. and Mundy, C.N., 2018. Marine heatwaves off eastern Tasmania: Trends, interannual variability, and predictability. Progress in Oceanography, 161, pp.116-130.

Reynolds, Richard W., Thomas M. Smith, Chunying Liu, Dudley B. Chelton, Kenneth S. Casey, Michael G. Schlax, 2007: Daily High-Resolution-Blended Analyses for Sea Surface Temperature. J. Climate, 20, 5473-5496.

Contact
-------

Zijie Zhao

Department of Earth System Science, University of California, Irvine

Irvine, CA 92697-3100, USA

E-mail: <zijie.zhao@utas.edu.au>

Maxime Marin

CSIRO Oceans & Atmosphere, Indian Ocean Marine Research Centre

Crawley 6009, Western Australia, Australia

E-mail: <Maxime.Marin@csiro.au>

---

After detecting marine heatwaves with `m_mhw`, use [**ExtremeTracker**](https://github.com/ZijieZhaoMMHW/ExtremeTracker) to follow them through space and time in MATLAB or Julia. This [MATLAB example](https://github.com/ZijieZhaoMMHW/ExtremeTracker/blob/main/examples/matlab/12_pacific.md) shows how two tracking methods group the same daily heatwave patches into different events.
