# Marine heatwave detection off eastern Tasmania

[Toolbox README](../../README.md) · [Input](#input) · [Test environment](#test-environment) · [Timing](#measurement-and-validation) · [Event agreement](#agreement-between-catalogues)

Here we asked how long it takes to detect MHWs when we already have SST in memory and when we start from the same NetCDF file. We ran each configuration **20 times** after warm-up. All 28 configurations reproduced their own event catalogues in every run.

## Observed results

![Computation and total elapsed time for 28 configurations, in order of median time including NetCDF input. Dots show medians and lines span the middle 50% of 20 runs.](../../figures/netcdf_20_runs_preview.png)

[Summary and quartiles](results/ranking.csv) · [All 560 trials](results/trials.csv) · [Pairwise comparisons](results/matches.csv) · [Ten event fields](results/full10.csv)

The table gives the **median [25th–75th percentiles]** in seconds. We sort by the unrounded median including file I/O. Blue dots show computation and orange dots include file I/O. Short intervals can fall within the dot.

| Implementation | Percentile or mode | Compute (s) | With file I/O (s) | MHWs |
|---|---|---:|---:|---:|
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (8 threads) | Type 7 | 0.0780 [0.0772–0.0788] | 0.1000 [0.0987–0.1006] | 70,777 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (8 threads) | Type 5 | 0.0781 [0.0769–0.0795] | 0.1004 [0.0990–0.1009] | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detectc_cpu` (8 threads) | Type 5 | 0.0881 [0.0872–0.0887] | 0.1101 [0.1092–0.1107] | 70,097 |
| **MATLAB + C++ `detectc_cpu` (8 threads)** | Type 5 | **0.0773 [0.0763–0.0807]** | **0.1170 [0.1154–0.1209]** | 70,097 |
| **MATLAB + C++ `detect_cpu` (8 threads)** | Type 5 | **0.0792 [0.0780–0.0846]** | **0.1192 [0.1176–0.1259]** | 70,097 |
| **MATLAB + C++ `detect_cpu` (8 threads)** | Type 7 | **0.0803 [0.0791–0.0820]** | **0.1202 [0.1184–0.1244]** | 70,777 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (8 threads) | `m_mhw` | 0.1109 [0.1106–0.1113] | 0.1479 [0.1476–0.1486] | 70,097 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (8 threads) | `standard` | 0.1111 [0.1109–0.1118] | 0.1481 [0.1478–0.1489] | 70,777 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (1 thread) | `m_mhw` | 0.3166 [0.3162–0.3175] | 0.3538 [0.3530–0.3555] | 70,097 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) (1 thread) | `standard` | 0.3205 [0.3192–0.3210] | 0.3575 [0.3560–0.3584] | 70,777 |
| [heatwave3](https://github.com/robwschlegel/heatwave3) (8 threads) | Gridded | 0.3074 [0.3067–0.3084] | 0.3891 [0.3873–0.3911] | 70,768 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect` | Type 5 | 0.4632 [0.4622–0.4636] | 0.4854 [0.4836–0.4863] | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (1 thread) | Type 5 | 0.4640 [0.4636–0.4649] | 0.4860 [0.4854–0.4869] | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect` | Type 7 | 0.4665 [0.4660–0.4672] | 0.4883 [0.4879–0.4892] | 70,777 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detect_cpu` (1 thread) | Type 7 | 0.4662 [0.4655–0.4674] | 0.4887 [0.4876–0.4900] | 70,777 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detectc_cpu` (1 thread) | Type 5 | 0.4746 [0.4737–0.4753] | 0.4964 [0.4952–0.4975] | 70,097 |
| [Julia](https://github.com/ZijieZhaoMMHW/m_mhw.jl) `detectc` | Type 5 | 0.4743 [0.4737–0.4752] | 0.4964 [0.4956–0.4974] | 70,097 |
| **MATLAB + C++ `detectc_cpu` (1 thread)** | Type 5 | **0.4764 [0.4725–0.4838]** | **0.5282 [0.5235–0.5359]** | 70,097 |
| **MATLAB + C++ `detect_cpu` (1 thread)** | Type 7 | **0.4795 [0.4760–0.4881]** | **0.5310 [0.5269–0.5402]** | 70,777 |
| **MATLAB + C++ `detect_cpu` (1 thread)** | Type 5 | **0.4802 [0.4754–0.4889]** | **0.5312 [0.5259–0.5415]** | 70,097 |
| **Pure MATLAB `detect`** | Type 5 | **0.5223 [0.5185–0.5593]** | **0.5633 [0.5577–0.5994]** | 70,097 |
| **Pure MATLAB `detectc`** | Type 5 | **0.5255 [0.5195–0.5469]** | **0.5699 [0.5588–0.5882]** | 70,097 |
| **Pure MATLAB `detect`** | Type 7 | **0.5920 [0.5840–0.6324]** | **0.6327 [0.6230–0.6730]** | 70,777 |
| [heatwave3](https://github.com/robwschlegel/heatwave3) (1 thread) | Gridded | 2.1348 [2.1306–2.1453] | 2.1888 [2.1831–2.1934] | 70,768 |
| [Original MATLAB](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) `detectc` | Type 5 | 3.9524 [3.9288–4.1817] | 3.9917 [3.9677–4.2219] | 70,097 |
| [Original MATLAB](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) `detect` | Type 5 | 4.1083 [4.0651–4.1966] | 4.1505 [4.1061–4.2353] | 70,097 |
| Oliver’s [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) | Per cell | 86.1181 [85.5225–88.0154] | 86.2001 [85.6041–88.0987] | 70,777 |
| [heatwaveR](https://github.com/robwschlegel/heatwaveR) | Per cell | 116.5360 [114.6905–118.1715] | 116.6080 [114.7597–118.2468] | 70,768 |

With eight threads and the default Type 5 percentile, `detect_cpu` took 78.1 ms in Julia and 79.2 ms in MATLAB with the data in memory. Reading and preparing the input took 22.0 and 40.1 ms, respectively. We take the median of each measurement separately. The middle 50% of the computation times overlap.

## Input

From the toolbox root, run `python3 testing/netcdf/scripts/prepare.py data run` to create `run/tasman.nc` from the 35 annual SST files. The [preparation script](scripts/prepare.py) checks the values after reading the NetCDF file back into memory.

The file has 32 × 32 grid points and 12,784 daily SST fields from 1982 to 2016. Of the 1,024 cells, 941 have complete records and 83 are land. We used **1982–2005** for the climatology and threshold and **1993–2016** for detection. We used the 90th percentile, an 11-day sampling window, 31-day smoothing, a minimum duration of five days and a maximum gap of two days.

The SHA-256 of `tasman.nc` was `c86d0b0759dc935cd12a114f93fb30fb292f57d7416a8626fd159f15eae244d6`.

## Test environment

We ran the comparison on **2 January 2027**, from **08:25:53 to 09:48:38 PST (UTC−08:00)**. The full session took 1 h 22 min 45 s, including setup, warm-up and checks between runs. For each configuration we report the median and quartiles of 20 timed runs.

| Component | Test setup |
|---|---|
| Computer | MacBook Air (Mac16,12), Apple M4, 10 CPU cores (4 performance and 6 efficiency), 16 GiB of unified memory |
| System and storage | macOS 15.3 (24D2059), internal SSD (APFS). We left the file cache enabled. |
| MATLAB | R2020a Update 8 (9.8.0.1873465), Intel x86-64 under Rosetta, including the C++ CPU functions |
| Julia | 1.12.3, native arm64. We started Julia with `--threads=8` and used the requested number of workers for each CPU call. |
| Python | 3.12.16, native arm64, netCDF4 1.7.6. We used NumPy 1.26.4 for Oliver’s original code and NumPy 2.3.5 for the two grid packages. |
| Python grid packages | [marine-extremes](https://github.com/Radianjayjay/marine-extremes) 0.2.4 and [heatwave3](https://github.com/robwschlegel/heatwave3) 1.6.4, with xarray 2025.6.1 and pandas 2.2.3 |
| R | 4.2.3, Intel x86-64 under Rosetta, [heatwaveR](https://github.com/robwschlegel/heatwaveR) 1.0.0, ncdf4 1.19 and data.table 1.14.2 |
| Runs | 28 configurations × 20 runs after warm-up. We ran one configuration at a time on the same `tasman.nc` file. |

We used one and eight threads where indicated. We did not pass a thread count to the pure MATLAB or pure Julia functions. The timings apply to this grid, machine and software setup.

## Measurement and validation

We computed the climatology and threshold afresh and stopped the timer when each method returned its native event catalogue with categories. We excluded startup, compilation, warm-up, subsequent conversion to tables, CSV export and validation. We kept all 20 runs, including the slowest. We left out `detects` and `detects_cpu` because they skip event statistics.

- **MATLAB, Julia, Oliver and heatwaveR.** We timed each run at file opening, when the input was ready and when the catalogue was ready. The second interval gives the computation time. The whole run gives the time with file I/O.
- **[marine-extremes](https://github.com/Radianjayjay/marine-extremes) 0.2.4.** We timed `detect` with an in-memory xarray dataset and with the NetCDF path. The compute time includes input preparation inside the detector and assembly of the event catalogue.
- **[heatwave3](https://github.com/robwschlegel/heatwave3) 1.6.4.** For the in-memory measurement we called the same release’s C++ functions `compute_climatology_grid` and `detect_events_grid` on arrays in their native layout. For the file measurement we used `ts2clm3` and `detect_event3`, including the required climatology and event files with compression off.
- For both grid packages we alternated the order of the two calls and checked their results in every trial. Both paths matched in all seven exported fields. The difference between their timings includes interface costs, so we leave `read_s` empty for these methods.
- **[Oliver’s marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves/tree/d7292bf08ade0af213fa760b0d7e4adfe5f52894)** and **[heatwaveR](https://github.com/robwschlegel/heatwaveR/tree/e0ae30dc48f3eee1e25190e97916a2223126f714) 1.0.0** processed each ocean cell in turn. We retained the NetCDF time array and five available days beyond the baseline for Oliver’s `alternateClimatology`. We used `ts2clm` and `detect_event` with categories in R. Both workflows produce additional metrics.

The MATLAB versions were [`bdcbcc3`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/bdcbcc3c153cf2831f9929257ec9543a3016da6f) and [`1341beb`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy). We used [m_mhw.jl at `03f1d29`](https://github.com/ZijieZhaoMMHW/m_mhw.jl/tree/03f1d29490f20a0879bf2adc5e5735bccbd6466f). We rotated the order within each MATLAB and Julia session. We ran the one-thread MATLAB CPU functions in a separate session with `-singleCompThread`.

## Agreement between catalogues

- For the same percentile rule, the MATLAB and Julia catalogues agreed exactly in [all ten event fields](results/full10.csv). We checked the original double-precision values before exporting them to CSV.
- Type 5 gave **70,097 MHWs** and Type 7 gave **70,777 MHWs**. The two catalogues shared **64,817** events with the same grid point, onset and end. [marine-extremes](https://github.com/Radianjayjay/marine-extremes) reproduced the Type 5 results with `m_mhw` and the Type 7 results with `standard` for dates, duration and category.
- With Type 7 we matched **all 70,777** events from Oliver’s [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) by grid point, dates, duration and category. The largest difference in peak intensity was below 2 × 10⁻¹⁴ °C.
- [heatwaveR](https://github.com/robwschlegel/heatwaveR) and [heatwave3](https://github.com/robwschlegel/heatwave3) agreed on **70,768 MHWs** by grid point, dates, duration and category. Of these, **70,394** matched Oliver’s results by grid point and dates. Among the matches, 48 categories differed and the largest difference in peak intensity was 0.00433 °C.

For each [pair of methods](results/matches.csv) we matched the grid point, onset and end before comparing duration, peak intensity and category. The grid-day overlap is the number of heatwave grid days common to both catalogues divided by their union, including days in joined gaps. Type 5 and Type 7 shared **98.69%** of their heatwave grid days. Oliver and heatwaveR shared **99.91%**.

The seven shared fields are `x`, `y`, start, end, duration, peak intensity and category. In MATLAB and Julia we also checked mean intensity, the standard deviation and cumulative intensity. The [ten-field comparison](results/full10.csv) uses Type 5 from the earlier MATLAB version and Type 7 from pure MATLAB as references. The `equal_all_10_to_old` column in the trial file compares against Type 5 only. A zero for Type 7 is expected.

Oliver’s decline rate was undefined for 57 events that peaked and ended on 31 December 2016. We [counted these cases](results/oliver_decline_check.csv) in runs 2–20 after observing the warning in the first run. Decline rate is outside the seven shared fields.

## Separate checks

See the [earlier three-run comparison](previous.md), its [Python and R diagnostics](previous.md#python-and-r-diagnostics) and the [separate full-output checks](results/full_outputs.csv). The original scripts and their `summary.csv`, `runs.csv` and `event_overlap.csv` belong to that earlier comparison. The 20-run tables above use fresh measurements throughout.
