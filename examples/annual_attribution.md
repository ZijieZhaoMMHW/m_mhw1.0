# Four ways to assign marine heatwaves to calendar years

Run [annual_attribution.m](annual_attribution.m) section by section in MATLAB. Add the root folder of [m_mhw1.0](https://github.com/ZijieZhaoMMHW/m_mhw1.0) to the MATLAB path first. The script reads the annual SST files from the toolbox’s data folder.

## 1. Load SST and detect events

The example uses daily NOAA OI SST V2 at grid point (1,2) off eastern Tasmania. It follows the toolbox’s [original example](https://github.com/ZijieZhaoMMHW/m_mhw1.0/blob/master/examples/an_example.m), with a fixed 1982–2005 climatology and continuous detection over 1993–2016. The same catalogue supplies all four annual summaries.

## 2. Follow one event across New Year

Event 37 lasted 48 days, from 27 November 2007 to 13 January 2008, and reached its maximum intensity in 2008. The table shows this event’s contribution alone. Each entry gives assigned duration in days and peak intensity in °C. A dash indicates that the rule assigns this event to a different year.

| Annual attribution | 2007 | 2008 |
|---|---:|---:|
| Start year | 48 d, 3.41 °C | — |
| Peak year | — | 48 d, 3.41 °C |
| All touched years | 48 d, 3.41 °C | 48 d, 3.41 °C |
| Clipped year | 35 d, 2.89 °C | 13 d, 3.41 °C |

Peak-year attribution uses the first day on which the event reaches its lifetime maximum. Clipped-year attribution retains every day in the detected interval, including joined gaps and fragments shorter than five days.

## 3. Read the annual results

The MATLAB table `contribution` gives the properties of each assigned event or fragment. The table `annual` contains one row per year and rule. Frequency counts assigned units. Mean duration and mean event-maximum intensity are unweighted means across those units. At this fully observed point, a year with no assigned events has frequency zero and both means are NaN.

![Annual frequency, mean duration and mean event-maximum intensity under the four rules](https://github.com/ZijieZhaoMMHW/m_mhw1.0/blob/master/store_figure/annual_attribution.png)

The all-touched-years and clipped-year frequency curves coincide. Each event contributes one count to every year it touches under either rule. Their duration and intensity curves can differ because clipping changes the properties assigned to each year.
