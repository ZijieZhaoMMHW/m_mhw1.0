# Why can MHWs last longer with little change in mean peak intensity?

Here we examine how background warming alone affects the intensity and duration of marine heatwaves (MHWs). Run [analytical_warming.m](analytical_warming.m) section by section in MATLAB, starting in the toolbox root.

```matlab
addpath(pwd)
run('examples/analytical_warming.m')
```

Here we use a fixed threshold and calculate the results analytically. This example requires no SST data, additional toolboxes or MEX compilation.

## 1. Warm the same three pulses

We represent the daily SST anomaly as $T(t)=m+A\exp[-t^2/(2w^2)]$, where $m$ is the background anomaly, $A$ is the pulse amplitude and $t$ is the number of days from the centre of the pulse. We use the same width ($w=20$ days) for all three pulses. An MHW occurs when the anomaly exceeds 1.30 °C for at least five consecutive days.

```matlab
day = (-60:60)';
pulse = exp(-0.5*(day/20).^2)*[0.4 0.9 1.6];
sum(pulse > 1.3)
sum(pulse+0.7 > 1.3)
```

| Days above the threshold | Pulse 1 | Pulse 2 | Pulse 3 |
|---|---:|---:|---:|
| Original background | 0 | 0 | 25 |
| After 0.70 °C warming | 0 | 37 | 57 |

Only pulse 3 was initially detected. Its peak increases from 1.60 to 2.30 °C. Pulse 2 now also qualifies, with a peak of 1.60 °C. Averaging over both events gives a peak of 1.95 °C and a duration of 47 days. Thus the mean peak rises by only 0.35 °C, whereas mean duration increases from 25 to 47 days.

![Three illustrative pulses before and after warming, followed by analytical means for normally distributed amplitudes](../store_figure/analytical_warming.png)

## 2. Repeat the comparison for normally distributed amplitudes

The lower panels are **not averages of the three pulses above**. Here we keep the distribution of amplitudes unchanged, with a mean and standard deviation of 0.30 °C. The function [mhw_warming](../mhw_warming.m) calculates the expectations directly, without drawing random samples.

```matlab
warming = 0:0.05:0.70;
result = mhw_warming(warming,1.3,20,0.3,0.3);
disp(result([1 end],:))
```

The five central days must all exceed the threshold. As the pulses are symmetric, it is sufficient to check day 2. The probability that day $j$ exceeds the threshold is $p_j=\Pr[A>(1.30-m)\exp(j^2/(2w^2))]$. Thus `Probability` is $p_2$. Among the detected events, the fraction still above the threshold on day 3 is $p_3/p_2$. These events contribute two additional days, one on either side of the peak. We repeat this calculation for days 4, 5 and so on.

## 3. Compare the two sets of events

The dashed lines follow only the pulses that qualified at zero warming. Their start and end dates can change. The solid lines include all pulses that qualify at each warming level. Peak intensity is measured relative to the fixed climatological mean, not relative to the threshold.

| Mean over detected events | Before warming | Original events after warming | All events after warming |
|---|---:|---:|---:|
| Peak intensity (°C) | 1.384 | 2.084 | 1.460 |
| Duration (days) | 12.9 | 51.8 | 24.7 |

Newly detected events lower **both** means relative to the original subset. In this example their inclusion offsets most of the increase in peak intensity. The original pulses now cross the threshold earlier and fall below it later, so mean duration still nearly doubles. None of the pulses has become wider.

Try changing the amplitude distribution, e.g. `mhw_warming(warming,1.3,20,0.6,0.3)`. How does the difference between the two curves change?

These isolated pulses cannot merge. Their odd durations follow from symmetry about an integer day, not from the MHW definition. For observed SST with a seasonally varying threshold, see [the original detection example](an_example.md).
