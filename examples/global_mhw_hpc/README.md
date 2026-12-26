# Global marine heatwave detection on a supercomputer

How long does it take to detect marine heatwaves in the global ocean? Here we use 42 years of daily [NOAA OI SST V2.1](https://www.ncei.noaa.gov/products/optimum-interpolation-sst) on [UCI HPC3](https://rcic.uci.edu/slurm/examples.html). We detect MHWs from 1 January 1982 to 31 December 2023 using the climatology and 90th percentile from **1982 to 2012**, including both years.

![Mean MHW frequency, duration, intensity and days for the global ocean](../../figures/global_mhw.png)

## 1. How could we divide such a large dataset?

The SST has 1,440 longitudes, 720 latitudes and 15,340 days. Reading the whole array into MATLAB as double precision would take about 127 GB. Here we read only 45 × 45 grid points at a time. We have 512 blocks and each contains the complete time series. This also allows a MHW in December to continue into January.

Firstly, let’s have a look at one block off Tasmania. After [preparing the SST](#3-submitting-the-jobs), start MATLAB in this folder. Compile the CPU version on the cluster using the same MATLAB module as in the batch jobs.

```matlab
addpath('../../m_mhw')
folder=getenv('MHW_DIR');
[sst,t,ix,iy]=read_block(folder,142);
size(sst)
dates={datenum(1982,1,1),datenum(2012,12,31),datenum(1982,1,1),datenum(2023,12,31)};

MHW=detect(sst,t,dates{:});
MHW1=detect_cpu(sst,t,dates{:},'NumThreads',1);
MHW8=detect_cpu(sst,t,dates{:},'NumThreads',8);
disp([height(MHW) height(MHW1) height(MHW8)])
```

Using eight CPUs for this check, we obtained 190,994 MHWs in each case. These are events at individual grid points. We did not join events at neighbouring grid points. The [check](check_block.m) also compares the first and last SST fields, 29 February 2000 and 31 December 2012 with the original files.

## 2. Choosing the detection method

What if we submit a large number of jobs and request only one CPU for each of them? We could also assign eight CPUs to each task and run fewer tasks at the same time. Here we keep 64 CPUs for each comparison.

| Method in [global_mhw.m](global_mhw.m) | Function | Parallel tasks | CPUs per task | Blocks per task |
|---|---|---:|---:|---:|
| `matlab` | **`detect`** | 64 | 1 | 8 |
| `cpu1` | **`detect_cpu`** with `'NumThreads',1` | 64 | 1 | 8 |
| `cpu8` | **`detect_cpu`** with `'NumThreads',8` | 8 | 8 | 64 |

[plan_blocks.m](plan_blocks.m) sorts the blocks by the number of ocean points on the first day and reverses every other group of 64. Each task begins at its own position in the list and reads every 64th or every eighth block. We read all the blocks and skip detection where there is no SST. We keep all ocean cells with data, including regions with seasonal sea ice.

We use the same [detection settings](../../docs/detection.md) for all the blocks. The default MATLAB percentile is Type 5. We use an 11-day sampling window, 31-day smoothing, a minimum duration of five days and a maximum gap of two days. The comparison includes SST equal to the threshold. Only observations from 1982 onwards are available for the first baseline window. No daily SST anomalies or categories are requested as extra output.

## 3. Submitting the jobs

Our daily files are named `sst_subset_19820101.nc` through `sst_subset_20231231.nc`. Each file contains the global `sst` field, packed as signed 16-bit integers with a scale factor of 0.01, zero offset and fill value −999. The first grid point is at 0.125°E, 89.875°S. If your files use different names, packing or coordinates, please check [prepare_sst.m](prepare_sst.m) and [check_block.m](check_block.m) first.

Copy the toolbox to the cluster once. From the toolbox root on the login node, set the following paths and your Slurm account. Use absolute paths on shared storage. Start with an empty output folder and allow about 60 GB for the packed SST, event files and summaries.

```bash
cd examples/global_mhw_hpc
export OISST_DIR=/path/to/daily/OISST
export MHW_DIR=/path/to/my/global_mhw
export SBATCH_ACCOUNT=your_account
export SBATCH_PARTITION=free
export MATLAB_MODULE=MATLAB/R2024b
bash submit_jobs.sh
squeue -u "$USER"
```

[submit_jobs.sh](submit_jobs.sh) submits four dependent jobs. Each starts when the preceding job completes successfully.

1. [Prepare the SST](prepare.sbatch). Check each file’s date, grid and packing. Read each daily field once and rearrange the original integers by spatial block in 42 annual files. [read_block.m](read_block.m) reads the same sections of these files for all three methods, applies the original single precision scale factor and converts the SST to double. Missing values are NaN.
2. [Check one block](check.sbatch). Compile the C++ detector once and check the SST, event dates and results from both `detect_cpu` calls.
3. [Detect MHWs](run_mhw.sbatch). We run three successive `srun` steps in the same allocation. Each process starts MATLAB with `-singleCompThread`. Only the `detect_cpu` calls take `NumThreads`. We group the short tasks as suggested in the [HPC3 job examples](https://rcic.uci.edu/slurm/examples.html). Each process reads and writes its own blocks. No MATLAB parallel pool is needed.
4. [Compare and merge](compare.sbatch). Compare the three catalogues, then assemble the global maps and indices. [report_timings.m](report_timings.m) uses the timings from the detection job.

If a job is interrupted, use the same paths and rerun `bash submit_jobs.sh` with unchanged code, settings and SST. Completed blocks with both a MAT file and a timing record are skipped. Use a fresh output folder when changing the data or settings, or measuring a full run.

## 4. Comparing computing time and results

Here we used MATLAB R2024b on UCI HPC3. We ran the whole example twice, each time on one AMD EPYC 9684X node with 64 CPUs. We ran the methods in the order `matlab`, `cpu1` and `cpu8`. The three methods used the same 512 input blocks. There were 691,150 grid points with SST and 74 blocks without SST. Here are the results of our first run.

| Method | Elapsed (s) | Read (s) | Detect (s) | Save (s) | Allocated core hours | Max RSS per task (GiB) |
|---|---:|---:|---:|---:|---:|---:|
| **`detect_cpu`** (8 threads) | **95.932** | 67.41 | 10.38 | 1.43 | 1.705 | 1.87 |
| **`detect_cpu`** (1 thread) | **106.634** | 43.54 | 9.77 | 0.19 | 1.896 | 1.81 |
| **`detect`** | **113.122** | 15.90 | 50.23 | 0.28 | 2.011 | 1.93 |

We measured [elapsed time](results/steps.csv) from just before `srun` to its return, including MATLAB startup and shutdown, reading SST, detecting MHWs and saving the event catalogues. We first summed the block times within each task, then took the mean across concurrent tasks for the **Read**, **Detect** and **Save** columns. These three averages do not sum to the elapsed time. The read timer includes unpacking SST and finding ocean cells. The save timer covers the event MAT file. [Allocated core hours](results/timings.csv) are 64 times the step duration in hours. [Max RSS](results/slurm.csv) is Slurm’s largest recorded resident memory of an individual task in each step.

With 64 tasks, mean detection time decreased from **50.23 s** for `detect` to **9.77 s** for `detect_cpu`. Mean reading time increased from 15.90 to 43.54 s. For the complete job step, eight tasks with eight C++ threads each gave the shortest time in this run, **15.2% less** than `detect`. File system load, caching and the cost of starting multiple MATLAB sessions can affect this comparison.

The common preparation job took 249 s and the one-block check including compilation took 34 s. The detection job waited 124 s for its dependencies and started in the same second that it became eligible. The three steps shared this allocation. Slurm reported 64 CPUs in every step, including the step that changed the request to eight CPUs per task. Comparing the catalogues and assembling the maps took another 63 s. We exclude these common steps from the table above.

### What if we run the whole example again?

We prepared the SST again in an empty folder and repeated the comparison on another node of the same model. Every method processed all 512 blocks again.

| Method | Elapsed (s) | Read (s) | Detect (s) | Save (s) | Allocated core hours | Max RSS per task (GiB) |
|---|---:|---:|---:|---:|---:|---:|
| **`detect_cpu`** (1 thread) | **88.473** | 25.98 | 10.35 | 0.21 | 1.573 | 1.80 |
| **`detect_cpu`** (8 threads) | **115.010** | 84.42 | 10.29 | 1.14 | 2.045 | 1.87 |
| **`detect`** | **121.607** | 21.46 | 49.99 | 0.17 | 2.162 | 1.94 |

This time, 64 tasks with one C++ thread each finished first. For the same configuration, mean reading time per task fell from 43.54 to 25.98 s. With eight tasks it increased from 67.41 to 84.42 s. Mean detection time for both `detect_cpu` configurations remained close to 10 s. It is worth trying both ways of submitting the jobs on your own cluster.

Preparing the SST, checking one block and comparing the results took 233, 35 and 69 s, respectively. See the [repeat timings](results/repeat/timings.csv), [job steps](results/repeat/steps.csv), [Slurm allocations](results/repeat/slurm.csv) and block indices for [MATLAB](results/repeat/matlab_index.csv), [`detect_cpu` with one thread](results/repeat/cpu1_index.csv) and [`detect_cpu` with eight threads](results/repeat/cpu8_index.csv).

Slurm may warn when the last step requests eight CPUs per task within the original 64-task allocation. On HPC3 we checked that all three steps completed with 64 CPUs each. To check the number of tasks, CPU allocation and memory after a run, use the detection job ID printed by the submission script.

```bash
sacct -j "$job_id" --format=JobID,NTasks,AllocCPUS,ElapsedRaw,TotalCPU,MaxRSS,State
```

### Do we get the same MHWs?

Yes. Each catalogue contains **65,769,177 MHWs**. All 65,769,177 matched by grid point, onset and end. Duration, maximum intensity and category also agreed exactly. Both `detect_cpu` runs returned identical values across all ten columns of all 512 blocks, including the locations of NaNs.

The [comparison](compare_results.m) checks the event tables before computing the maps. Both runs gave the same [comparison of all ten fields](results/agreement.csv). These were the only differences between pure MATLAB and either `detect_cpu` configuration, using exact numerical equality.

| Property | Events with a difference | Maximum absolute difference |
|---|---:|---:|
| Mean intensity (`int_mean`) | 2,954,712 | 1.24 × 10⁻¹⁴ °C |
| Standard deviation (`int_var`) | 2,144,560 | 4.00 × 10⁻¹⁵ °C |
| Cumulative intensity (`int_cum`) | 3,094,123 | 4.09 × 10⁻¹² °C·days |

The differences are consistent with floating-point rounding. See the [comparison of all ten columns](results/agreement.csv) for the unrounded values. Each row counts differences in one property. An event can contribute to more than one row. Here we only requested events, so these comparisons cover the catalogues. For separate tests of the daily outputs, see the [Tasmanian example](../../testing/netcdf/README.md).

## 5. Working with the global results

We add the offsets of each block to `xloc` and `yloc` before saving. [merge_results.m](merge_results.m) creates one catalogue index per method, in block order. We can then [read the event table](read_catalogue.m) for any group of blocks without loading all the events into memory.

```matlab
folder=getenv('MHW_DIR');
MHW=read_catalogue(folder,'matlab',142);
load(fullfile(folder,'global_stats.mat'),'lon','lat')
MHW.lon=lon(MHW.xloc)';
MHW.lat=lat(MHW.yloc)';
MHW(1:5,:)
```

To join the whole catalogue, use `1:512` as the last input on a node with enough memory. The [MATLAB](results/matlab_index.csv), [`detect_cpu` with one thread](results/cpu1_index.csv) and [`detect_cpu` with eight threads](results/cpu8_index.csv) indices give the number of MHWs, row range, task and timings of each block. Each of the 512 files per method contains the same ten columns as [detect](../../m_mhw/detect.m), stored as a numeric array.

## 6. Plotting the MHW properties

With [M_Map](https://www.eoas.ubc.ca/~rich/map.html) on the MATLAB path, use [plot_global_mhw.m](plot_global_mhw.m) to draw the four maps from the MATLAB catalogue. For plotting on your own computer, copy only `global_stats.mat` to a local folder and pass that folder to the function.

```matlab
plot_global_mhw(folder)
```

Here we divide the number of events and the sum of their durations by 42 to obtain mean annual frequency and MHW days. Mean duration and mean intensity are averages over events at each grid point. We give each event the same weight. A grid point with SST and no events has zero frequency and days, and undefined mean duration and intensity. Land is masked. The end colours include values outside the limits indicated on each colour bar. A separate ice mask was not applied. Where SST remains near freezing, long periods at the threshold can lead to unusually long events. Please consider this when interpreting polar regions.
