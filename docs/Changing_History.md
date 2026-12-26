Changing History
==================================================================

2018-12-14
-------------
Updating the algorithm to calculate the climatologies and thresholds with help from Maxime Marin (<Maxime.Marin@csiro.au>).

2023-6-16
-------------
Rewrite the `detect` function, enabling the category of MHW (Hobday et al., 2018) and adding a new output `category_ts`, which is the category of MHW on each day.
Rewrite the `mean_and_trend` function, making it much faster.
Rewrite the example for better interpretation. 

Ongoing changes:
Enabling different algorithms to detect MHWs.
Writing more examples, including seasonality of MHWs, analysis of MHW category, and more advanced MHW analysis such as EOF and basic machine learning methods.
Writing the algorithm to detect spatiotemporal MHWs, such as results in Sun et al. (2023) and Bonino et al. (2023).

2023-6-23
-------------
Adding a new example about analysis of seasonality and monthly variability of MHWs.

2023-6-27
-------------
Adding a new example about EOF analysis on MHW metrics.

2023-8-5
-------------
Adding a new example about MHW category analysis.

2023-9-20
-------------
Adding a new example about EOF analysis on MHW cumulative intensity.

2023-12-1
-------------
Fixing a small error in the function `detect`

2024-10-17
-------------
Fixing a small error in the function `mean_and_trend`

Earlier version of m_mhw
-------------------------
We kept the toolbox immediately before the MATLAB and CPU update under [`v1.0-legacy`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy) ([`1341beb`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/commit/1341beb7f2a9fc1dbb9c0b2977a9c21be27ecd9c)). Here you can [download the original functions, data and examples](https://github.com/ZijieZhaoMMHW/m_mhw1.0/archive/refs/tags/v1.0-legacy.zip).

2026-12-25   MATLAB and CPU update
--------------------------------------
Firstly, run [setup_mhw](../setup_mhw.m) from the toolbox root and try the [quick start](../examples/quick_start.md). Both versions are included in the same download.

- Added [`mhw_event_match`](detection.md#comparing-the-results) to check the event tables and cell arrays across MATLAB releases. We report small differences in intensity separately from changes to the events. The [NetCDF tests](../testing/netcdf/README.md) still check exact equality.
- The seasonal, category and EOF examples now identify ocean grid points from SST. This keeps grid points with SST and no MHWs in the analysis.
- Added a [global OISST example](../examples/global_mhw_hpc/README.md) on UCI HPC3. We detect MHWs from 1982 to 2023 using the 1982–2012 climatology and compare three ways of distributing the work across 64 CPUs.
- Added [`NumThreads`](detection.md#running-several-jobs) to `detect_cpu`, `detectc_cpu` and `detects_cpu`. The default is 8. Use `'NumThreads',1` for a single CPU per job. Added single-thread CPU runs to the [same-file comparison](../testing/netcdf/README.md).
- Added [`detects` and `detects_cpu`](detection.md#daily-intensity-without-an-event-table) for daily intensity without an event catalogue. One output returns `mhw_ts` directly. The original fourth output is retained. The optional fifth output now follows `detect` for both MHWs and MCSs. Rebuild the CPU version after updating.
- Moved the toolbox functions to [m_mhw](../m_mhw), the figures to [figures](../figures) and the tests to [testing](../testing). Run [setup_mhw](../setup_mhw.m) once per MATLAB session to use the toolbox and examples.
- Pure MATLAB detection uses shared calendar windows, spatial blocks and grouped event statistics.
- `detect_cpu` and `detectc_cpu` now run the full detector on up to eight C++ threads. Rebuild with `build_mhw_cpu`. Both percentile modes are supported.
- Added cross-engine cache checks and a same-file NetCDF benchmark against the public MATLAB implementation and other detection packages.
- Added joint warm and cold detection, reusable baseline output, a sample loader and regression tests.
- The cell interface now pads an external baseline using its supplied ClimTime, matching the table interface. Empty table results keep all ten columns.
