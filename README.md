# m_mhw

Detect marine heatwaves (MHWs) and marine cold spells (MCSs) in daily temperature records, from one site to a spatial grid. Both versions use the same calendar, event definitions and output formats.

[Quick start](examples/quick_start.m) · [Detection options and outputs](docs/detection.md) · [Compare performance](examples/mhw_efficiency.md) · [Change history](docs/Changing_History.md)

## Choose a version

| Version | Event table | Events by grid cell | Requirements |
|---|---|---|---|
| Pure MATLAB | `detect` | `detectc` | MATLAB, no compiler |
| MATLAB + C++ MEX | `detect_mex` | `detectc_mex` | Compile once. Up to eight CPU threads for the full detector |

Start MATLAB in the repository root. The pure MATLAB version accepts single or double data. For MATLAB R2020a and the reference tests, use the Statistics and Machine Learning Toolbox. Mapping examples use [M_Map](https://www.eoas.ubc.ca/~rich/map.html). Detection requires no mapping package or Parallel Computing Toolbox.

```matlab
addpath(pwd,fullfile(pwd,'examples'))
[sst,t,dates] = mhw_sample();
[MHW,clim,p90,intensity,category] = detect(sst,t,dates{:});
disp(MHW(1:5,:))
```

The included [NOAA OI SST V2 data](data) cover eastern Tasmania (147–155°E, 45–37°S) in 1982–2016. Using a 1982–2005 baseline and detecting in 1993–2016 gives 70,097 heatwaves and 34,414 cold spells.

```matlab
events = detect(sst,t,dates{:},'Event','both');
disp([height(events.MHW),height(events.MCS)])
local = detectc(sst,t,dates{:});
disp(local{1,2})
```

For a single cold tail, specify both `'Event','MCS'` and `'Threshold',0.1`. Request only the first output when you only need events.

## Build and verify the MEX version

```matlab
build_mhw_mex
E = detect_mex(sst,t,dates{:});
assert(isequaln(E,MHW))
test_mhw(true)
```

The C++ module computes the climatology, Type 5 or Type 7 thresholds, circular smoothing, run detection, gap merging, statistics, categories and optional daily grids. MATLAB handles input checks, calendar conversion and public output formats. Use double baseline data and probabilities. Both engines support `'percentile','python'` to switch to Type 7 interpolation while retaining the inclusive comparison. Rebuild the MEX after upgrading from the quantile-only version.

With Intel MATLAB on macOS, `build_mhw_mex('clang')` is an alternative using Apple Command Line Tools. Compiled files stay local. See the [build and validation notes](docs/detection.md#build-and-validate) for details.

Run `test_mhw()` to check the pure MATLAB version alone. Both test modes compare with the previous implementation kept under [testing/private](testing/private). See the [same-file NetCDF benchmark](testing/netcdf/README.md) for comparisons with the quantile-only MEX, the original MATLAB release and other packages.

## Examples and analysis

| Task | Walkthrough | MATLAB code |
|---|---|---|
| Detect both tails and plot events | [Tasmania](examples/an_example.md) | [an_example.m](examples/an_example.m) |
| Compare the two versions | [Timing and validation](examples/mhw_efficiency.md) | [mhw_efficiency.m](examples/mhw_efficiency.m) |
| Assign events across year boundaries | [Annual attribution](examples/annual_attribution.md) | [annual_attribution.m](examples/annual_attribution.m) |
| Analyse seasonality | [Monthly and seasonal metrics](examples/seasonality.md) | [seasonality.m](examples/seasonality.m) |
| Analyse severity | [Event categories](examples/category_analysis.md) | [category_analysis.m](examples/category_analysis.m) |
| Compute EOFs of MHW days | [Annual days](examples/mhweof.md) | [mhweof.m](examples/mhweof.m) |
| Compute EOFs of cumulative intensity | [Cumulative intensity](examples/mhweof_int.md) | [mhweof_int.m](examples/mhweof_int.m) |
| Explore background warming | [Idealised pulses](examples/analytical_warming.md) | [analytical_warming.m](examples/analytical_warming.m) |

Use [event_line](event_line.m) for site plots, [composites](composites.m) for composites and [mhw_warming](mhw_warming.m) for idealised temperature pulses. [mean_and_trend](mean_and_trend.m) retains the historical aggregation method. Check the annual attribution rules before interpreting trends.

## Citation and licence

Zhao, Z., & Marin, M. (2019). [A MATLAB toolbox to detect and analyze marine heatwaves](https://doi.org/10.21105/joss.01124). *Journal of Open Source Software*, 4(33), 1124.

[GPL-3.0](LICENSE.txt) · [Contributing](docs/Contributing_to_mmhw.md) · [Code of conduct](docs/Code_of_Conduct.md) · [Earlier MATLAB, Python and R comparisons](testing/compare_M_R.md)

The toolbox follows Hobday et al. (2016) and Schlegel et al. (2017). Related implementations include [marineHeatWaves](https://github.com/ecjoliver/marineHeatWaves) and heatwaveR. The joint percentile and parallel selection design also draws on [marine-extremes](https://github.com/Radianjayjay/marine-extremes). The C++ module here is independent and requires no Python or Rust installation.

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

School of Earth Science, The University of Melbourne

Parkville VIC 3010, Melbourne, Australia

E-mail: <zijie.zhao@utas.edu.au>

Maxime Marin

CSIRO Oceans & Atmosphere, Indian Ocean Marine Research Centre

Crawley 6009, Western Australia, Australia

E-mail: <Maxime.Marin@csiro.au>
