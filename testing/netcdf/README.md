# Same-file comparison on Tasmanian SST

The benchmark measures wall time from opening one NetCDF file through obtaining the native event catalogue. Each configuration runs three times after warm-up and recomputes its own climatology. The table ranks all 24 configurations from fastest to slowest by unrounded median wall time. Bold names and times highlight the current m_mhw functions.

## Observed results

With one thread, **`detect_mex`** took **0.5515 s** and pure MATLAB **`detect`** took **2.2675 s** to find the same 70,097 MHWs. This includes the NetCDF read. Using eight threads reduced the time for **`detect_mex`** to **0.2131 s**, a speedup of **2.59×** over one thread. Switching from the default Type 5 to Type 7 changes the percentile interpolation. The comparison operators remain inclusive.

We repeated all 48 MATLAB trials, including the original [m_mhw1.0](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c). We used `-singleCompThread` and `'NumThreads',1` for the single-thread comparison. With MATLAB's default computational thread limit of 10, we set `'NumThreads',8` for MEX. The 24 Python and R trials come from the earlier comparison on this machine using the same NetCDF file.

| Configuration | Median (s) | Range (s) | Events |
|---|---:|---:|---:|
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) `standard` (8 threads) | 0.1605 | 0.1552 – 0.1690 | 70,777 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) `m_mhw` (8 threads) | 0.1948 | 0.1867 – 0.2011 | 70,097 |
| **m_mhw-dev `detectc_mex` (Type 5, 8 threads)** | **0.2084** | 0.2056 – 0.2567 | 70,097 |
| **m_mhw-dev `detect_mex` (Type 7, 8 threads)** | **0.2131** | 0.1733 – 0.2175 | 70,777 |
| **m_mhw-dev `detect_mex` (Type 5, 8 threads)** | **0.2131** | 0.1860 – 0.2221 | 70,097 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) `standard` (1 thread) | 0.3702 | 0.3692 – 0.3714 | 70,777 |
| [heatwave3](https://github.com/robwschlegel/heatwave3) gridded (8 threads) | 0.4367 | 0.4304 – 0.5047 | 70,768 |
| [marine-extremes](https://github.com/Radianjayjay/marine-extremes) `m_mhw` (1 thread) | 0.4814 | 0.4259 – 0.4994 | 70,097 |
| **m_mhw-dev `detectc_mex` (Type 5, 1 thread)** | **0.5463** | 0.5365 – 0.5507 | 70,097 |
| **m_mhw-dev `detect_mex` (Type 5, 1 thread)** | **0.5515** | 0.5340 – 0.5591 | 70,097 |
| **m_mhw-dev `detect_mex` (Type 7, 1 thread)** | **0.5677** | 0.5630 – 0.5700 | 70,777 |
| **m_mhw-dev `detectc` (Type 5, default)** | **1.1681** | 1.0483 – 1.3019 | 70,097 |
| **m_mhw-dev `detect` (Type 5, default)** | **1.2654** | 0.9175 – 1.9080 | 70,097 |
| **m_mhw-dev `detect` (Type 7, default)** | **1.4468** | 1.1790 – 1.6270 | 70,777 |
| **m_mhw-dev `detect` (Type 5, 1 thread)** | **2.2675** | 2.2572 – 2.4262 | 70,097 |
| [heatwave3](https://github.com/robwschlegel/heatwave3) gridded (1 thread) | 2.2811 | 2.2547 – 2.2876 | 70,768 |
| **m_mhw-dev `detectc` (Type 5, 1 thread)** | **2.2832** | 2.2619 – 2.6696 | 70,097 |
| **m_mhw-dev `detect` (Type 7, 1 thread)** | **2.4271** | 2.3321 – 2.5342 | 70,777 |
| [m_mhw1.0](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c) `detectc` (Type 5, default) | 6.5398 | 6.3189 – 7.1766 | 70,097 |
| [m_mhw1.0](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c) `detect` (Type 5, default) | 6.7409 | 6.4666 – 6.8227 | 70,097 |
| [m_mhw1.0](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c) `detectc` (Type 5, 1 thread) | 8.9195 | 8.5680 – 9.0121 | 70,097 |
| [m_mhw1.0](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c) `detect` (Type 5, 1 thread) | 8.9206 | 8.7916 – 9.1361 | 70,097 |
| Oliver's [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) (sequential) | 128.8643 | 87.3461 – 154.0438 | 70,777 |
| [heatwaveR](https://github.com/robwschlegel/heatwaveR) (sequential) | 131.2070 | 124.5580 – 140.7730 | 70,768 |

Some Oliver runs overlapped development builds and validation. The same script took 87.00 s when run separately. See the [independent Python and R checks](#python-and-r-diagnostics) for the effect of the time array and a breakdown of the runtime.

The complete table covers [24 configurations](results/summary.csv) and [72 trials](results/runs.csv). See the [same-cell event comparison](results/event_overlap.csv) and [all six MATLAB outputs](results/full_outputs.csv). For each of 24 combinations of thread count (1 or 8), event mode, catalogue layout and percentile, pure MATLAB and full MEX agreed exactly across all outputs on this system. Default settings recovered all 70,097 warm events and 34,414 cold events in the example. With Type 7, all 70,777 warm events agreed with Oliver's module in cell, start, end and category. Computed peak intensities differed by at most 2 × 10⁻¹⁴ °C.

The [validation script](scripts/validate_netcdf.m) also checks `detects` and `detects_mex` against the daily outputs of `detect` at 1 and 8 threads for each combination of event mode and percentile rule. All 12 checks passed. The `series` rows in [full_outputs.csv](results/full_outputs.csv) leave the three catalogue fields blank. These checks run separately from the timings. We exclude both functions from the ranking because they skip the event catalogue and its statistics.

To plot all configurations shown in the [toolbox README](../../README.md), run [plot_performance.m](scripts/plot_performance.m) in MATLAB. It reads [summary.csv](results/summary.csv) and saves the [figure](../../figures/netcdf_performance.png).

## Input

Use the 35 annual SST arrays distributed with this repository. `scripts/prepare.py` checks the round trip through NetCDF with equal NaNs. All tests take the same uncompressed `tasman.nc` as their only SST input. File SHA-256 for this run was `c86d0b0759dc935cd12a114f93fb30fb292f57d7416a8626fd159f15eae244d6`. The SST array, including missing values, hashed in time/latitude/longitude order as little-endian float64, was `827c7e3e842e13e3ae11c86cefb5d11a56ed22515445958800eb00469b848a22`.

Daily data span 1982–2016 with 12,784 days and a 32 × 32 grid of which 941 cells have complete records and 83 are always missing. Use 1982–2005 for climatology and 1993–2016 for detection. All timers use warm events, P90, an 11-day sample window, 31-day smoothing, a minimum duration of five days and maximum gap of two days. Use the event catalogue with categories, without requesting extra daily grids.

## Reproduction

Use separate checkout directories for the current detector and [the public reference](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c). From the repository root, run [`setup_mhw`](../../setup_mhw.m) and [`build_mhw_mex`](../../m_mhw/build_mhw_mex.m) before measuring. This run used `build_mhw_mex('clang')` on Intel MATLAB for macOS. From the benchmark directory run the following commands using a new working directory.

```sh
mkdir -p run
"$PYGRID" scripts/prepare.py ../../data run
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
"$PYOLIVER" scripts/oliver.py run/tasman.nc run 3
Rscript --vanilla scripts/run_heatwaveR.R run/tasman.nc run 3
for profile in standard m_mhw hw3; do
  for n in 1 8; do
    "$PYGRID" scripts/gridded.py run/tasman.nc run "$profile" "$n" 3
  done
done
```

Start the following MATLAB section in `testing/netcdf` with MATLAB’s default thread settings. Use a fresh shell with the default thread environment after the Python and R runs. Use absolute paths for the two repositories. `dev` refers to the directory containing `setup_mhw.m`. `bench_matlab` makes local copies of the old entry points under unique names to isolate their private helpers. The table/cell comparison happens after the timers stop. Keep validation separate from timing.

```matlab
root = pwd;
dev = fileparts(fileparts(root));
legacy = '/path/to/checkout-1341beb';
addpath(dev,fullfile(root,'scripts'));
setup_mhw
nc = fullfile(root,'run','tasman.nc');
bench_matlab(nc,fullfile(root,'run'),dev,legacy,3,8);
validate_netcdf(nc,fullfile(root,'reproduced'),dev);
addpath(fullfile(dev,'testing'),'-end');
validate_type7(nc,fullfile(root,'reproduced'));
test_mhw(true);
```

For one thread, start a separate MATLAB session from `testing/netcdf`. Use the same public checkout as above. This writes `matlab_1_times.csv` alongside `matlab_times.csv`.

```sh
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
matlab -singleCompThread -batch "addpath('scripts'); bench_matlab(fullfile(pwd,'run','tasman.nc'),fullfile(pwd,'run'),fileparts(fileparts(pwd)),'/path/to/checkout-1341beb',3,1)"
```

Run `"$PYGRID" scripts/summarize.py run reproduced` for a local copy of the results including compressed event catalogues. The repository contains the small tables, with no duplicated SST file, event archives or compiled MEX binaries.

## Type 7 validation against the original release

The [direct regression test](../validate_type7.m) calls `detect_mex` and `detectc_mex` with `'percentile','python'` and compares them to their respective [frozen MATLAB versions](../private) from `1341beb`. The check runs separately from the benchmark. It compares each returned object with `isequaln`, preserving row order, cell layout and the locations of missing values.

For [all eight comparisons](results/type7_legacy.csv) at 1 and 8 threads, the event catalogue, climatology, thresholds, daily anomalies and daily categories were identical. Both layouts returned 70,777 MHWs at P90 and 34,751 MCSs at P10. This tests compatibility with the original MATLAB implementation. The comparison against Oliver's Python module covers the exported heatwave fields only.

## Python and R diagnostics

The following checks used the same file and the same event settings as the main benchmark. Each full-grid check ran once, separately from the 72 timed trials. These timings are excluded from the medians above.

| Full grid, 941 ocean cells | Seconds | Events |
|---|---:|---:|
| Oliver's [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves), [ordinary integer time array](results/diagnostics/oliver_ndarray.csv) | 77.086 | 70,777 |
| Oliver's [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves), [original time input](results/diagnostics/oliver_isolated.csv) | 86.996 | 70,777 |
| [heatwaveR](https://github.com/robwschlegel/heatwaveR), [with categories](results/diagnostics/R_full_times.csv) | 131.560 | 70,768 |

**Oliver's [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves).** The [NetCDF time coordinate](results/diagnostics/python_input.csv) was a NumPy masked array with zero masked dates. After checking this, we passed `np.asarray(t, dtype=np.int64)` for time and kept the original SST mask handling. All 70,777 exported rows were identical, including cell, dates, duration, peak and category. In 57 events that peaked and ended on the final day, the original module returned a nonfinite decline rate. We excluded that field from the comparison.

In a [paired sample of 48 cells](results/diagnostics/python_phases.csv), processing the same two calendars at every cell took 3.202 of 4.429 s (72.3%) with the original input. Climatology and thresholds took 0.992 s and event identification and statistics took 0.232 s. The integer array reduced the sample total to 3.449 s. These measurements used six timers in an in-memory copy of the function. The full-grid checks used the unmodified module.

**[heatwaveR](https://github.com/robwschlegel/heatwaveR).** Reading and finding ocean cells took 0.073 s, preparing and subsetting the series took 0.779 s, `ts2clm` took 75.166 s and `detect_event` with categories took 55.528 s. The exported catalogue matched the original run byte for byte.

Two separate tests alternated the order of calls across 48 cells. In the [classification test](results/diagnostics/R_category_AB.csv), reusing the same climatology and disabling categories reduced detection time from 2.946 to 2.600 s. In the [interface comparison](results/diagnostics/R_paths.csv), the classic path (1) took 6.413 s. Time series preparation, table reshaping and event processing in `make_whole_fast`, `clim_spread` and `proto_event` accounted for 5.328 s. The `clim_calc_cpp` step took 0.106 s. These nested timings are included in the total.

Path 3 used heatwaveR's `ts2clm3`, `detect_event3` and `category` and took 4.749 s. All 3,594 events matched path 1 by cell, dates and category. Peak intensity differences were at most 1.1 × 10⁻¹⁴ °C. Both paths exclude the common input read and initial data frame construction. This sample comparison is separate from the [heatwave3](https://github.com/robwschlegel/heatwave3) grid benchmark.

### Reproduce the diagnostics

Run from `testing/netcdf` after the main benchmark has generated `run/tasman.nc` and both reference catalogues. Use the same environments as above. The first command runs the original Python workflow once and writes `isolated/oliver_times.csv`, archived here as `oliver_isolated.csv`. The phase timer checks the pinned Oliver source file before instrumenting it.

```sh
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
"$PYOLIVER" scripts/oliver.py run/tasman.nc isolated 1
"$PYOLIVER" scripts/diagnose.py run/tasman.nc diagnostics run/oliver_events.csv
"$PYOLIVER" scripts/oliver_full.py run/tasman.nc diagnostics run/oliver_events.csv ndarray
Rscript --vanilla scripts/diagnose.R run/tasman.nc diagnostics run/heatwaveR_events.csv
Rscript --vanilla scripts/r_paths.R run/tasman.nc diagnostics
```

## Measurement and validation

- The MATLAB event-only timers include `ncread` for temperature and time. The original public release builds daily grids internally. `mex1` and `mex8` use the full detector with one and eight threads. `mex1c` and `mex8c` return events by cell. `pure7` and `mex7` switch to Type 7. The suffix `_1` marks the single-thread runs of `pure`, `old` and their variants, as well as `mex7_1`. The relative cost of the file read can be assessed from `read_s` and the median per-run difference `median_detection_s`.
- [marine-extremes](https://github.com/Radianjayjay/marine-extremes) 0.2.4 uses the event catalogue only with `compat='standard'` or `compat='m_mhw'` and a separate process per Rayon thread count. [heatwave3](https://github.com/robwschlegel/heatwave3) 1.6.4 runs `ts2clm3` then `detect_event3` through the Python interface. This includes writing the climatology and event NetCDF files with compression off. Optional pandas conversion is timed separately as `pandas_extra_s`.
- [heatwaveR](https://github.com/robwschlegel/heatwaveR/tree/e0ae30dc48f3eee1e25190e97916a2223126f714) 1.0.0 uses sequential `ts2clm` and `detect_event(categories=TRUE)`. [Oliver's original module](https://github.com/ecjoliver/marineHeatWaves/blob/d7292bf08ade0af213fa760b0d7e4adfe5f52894/marineHeatWaves.py) runs once per wet cell with `alternateClimatology` retaining five available shoulder days. A warning occurred in the original decline-rate calculation. Decline rates are outside the comparisons.
- All packages retain native calendar and interpolation rules, with optional rounding disabled in the heatwave packages. MATLAB Type 5 and Type 7 both retain inclusive comparisons. A matching event has the same cell, start and end. Event and grid-day Jaccard percentages are intersection divided by union. Peak and category differences are evaluated only on matching events. Matching on this input does not imply universal equivalence.
- `full_outputs.csv` compares the original public output objects from pure MATLAB and full MEX using `isequaln`, including all ten catalogue fields, C, Q, A, K and the cache. Both directions of cache reuse are also asserted. `test_mhw(true)` checks the default path against the frozen original for both warm and cold events.
- Apple M4, 10 cores, 16 GiB, macOS 15.3. MATLAB R2020a Update 8 and R 4.2.3 were x86_64 under Rosetta, Python 3.12.16 was arm64. MATLAB reported a computational thread limit of 10 by default and 1 with `-singleCompThread`. R used ncdf4 1.19, data.table 1.14.2 with one thread and Rcpp 1.0.9. PYGRID used NumPy 2.3.5, pandas 2.2.3, netCDF4 1.7.6, cftime 1.6.7, SciPy 1.16.3, xarray 2025.6.1, h5py 3.16.0 and pyarrow 20.0.0. PYOLIVER used NumPy 1.26.4 for compatibility and the unmodified original module on PYTHONPATH.
- Framework startup, compilation, validation, explicit exports to CSV and warm-up calls are excluded. OS file caches were left enabled. The MATLAB timing sessions ran sequentially. Some Oliver measurements overlapped development builds and validation. System load varied. Inspect the raw runs before interpreting small differences. These measurements apply to one grid and these APIs.
