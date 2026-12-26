# Compare pure MATLAB with eight-thread C++ MEX

Add the toolbox root and its examples directory to the MATLAB path. The [benchmark](mhw_efficiency.m) loads daily SST off eastern Tasmania from 1982 through 2016. It uses the 1982–2005 climatology and detects events in 1993–2016. No mapping package is needed.

```matlab
addpath(pwd,fullfile(pwd,'examples'))
timings = mhw_efficiency();       % detect, detectc
build_mhw_mex                     % once per platform
timings = mhw_efficiency(true);   % also detect_mex, detectc_mex
```

Each function receives identical inputs and returns all five scientific outputs. The first call per function warms up MATLAB and checks the result. The benchmark rotates function order and reports medians over five measured runs. Data loading and validation are outside the timer. Report the MATLAB version and platform with timings.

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

The same checks apply to `detect_mex` and `detectc_mex`. The cell array saves a global sort. Actual timing depends on the grid, event count and output size.

## Compare warm and cold events

```matlab
events = detect(sst,t,dates{:},'Event','both');
disp([height(events.MHW),height(events.MCS)])
```

Expected counts are 70,097 warm events and 34,414 cold spells. The shared calculation uses P90 and P10 from the same sample windows. Requesting only events omits the full daily output grids. For detailed numerical checks against the previous release, run `test_mhw(true)` after building the MEX.

## Example run

On one Mac with MATLAB R2020a Update 8 (MACI64), the median of five calls per function was 0.747 s for `detect`, 0.741 s for `detectc`, 0.424 s for `detect_mex` and 0.422 s for `detectc_mex`. These are in-memory times for this example. They exclude disk I/O, compilation and application startup. See the [individual measurements in seconds](../testing/tasman_benchmark.csv).
