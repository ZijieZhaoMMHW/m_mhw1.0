An example about applying **`m_mhw`** to real-world data
==================================================================

We provide an example about applying **`m_mhw`** to real-world data. In this example, we use **`m_mhw`** to detect and analyze MHWs off eastern Tasmania during 1993 - 2016 using SST data from 1982 to 2016.

Choosing the detection method
-------------

Firstly, let’s start MATLAB in the folder containing [setup_mhw.m](../setup_mhw.m). Here we use pure MATLAB in [an_example.m](an_example.m). If you would like to use the CPU version, run [build_mhw_cpu](../README.md#build-and-verify-the-cpu-version) once, comment out the `@detect` line and uncomment the `@detect_cpu` line. The default is eight threads. For [one CPU per job](../docs/detection.md#running-several-jobs), add `'NumThreads',1` at the end of the input arguments when calling the CPU function.

```matlab
setup_mhw
detector = @detect;       % Pure MATLAB
% detector = @detect_cpu; % CPU (C++), up to eight threads
```

Loading data
-------------

Firstly, let’s load NOAA OI SST data (Reynolds et al., 2007). Due to the limitation of file size in GitHub, these data are stored in folder [data](../data) for one year per file. We need to reconstruct these data into one combined dataset.

```matlab
[sst_full,time,dates] = mhw_sample();
```

The `sst_full` contains SST in [147-155E, 45-37S] in resolution of 0.25 from 1982 to 2016.

```matlab
size(sst_full); %size of data
load(fullfile(fileparts(which('mhw_sample')),'..','data','lon_and_lat.mat'));
datenum(2016,12,31)-datenum(1982,1,1)+1 % The temporal length is 35 years.
```

Detecting MHWs and MCSs
-------------

In this section we detect MHWs and MCSs off eastern Tasmania based on the definitions given by Hobday et al. (2016) and Schlegel et al. (2017). The climatology and thresholds (90th and 10th percentile) are calculated for SST during 1982 - 2005.

```matlab
% Here we detect marine heatwaves off eastern Tasmania based on the
% traditional definition of MHWs (Hobday et al. 2016). We detected MHWs
% during 1993 to 2016 for climatologies and thresholds in 1982 to 2005.
tic
[events,mclim,threshold,series] = detector(sst_full,time,dates{:},'Event','both');
MHW = events.MHW;
MCS = events.MCS;
m90 = threshold(:,:,:,1);
m10 = threshold(:,:,:,2);
mhw_ts = series(:,:,:,1);
mcs_ts = series(:,:,:,2);
clear series threshold
toc
```

Let’s have a look at these two resultant data (`MHW` and `MCS`).

```matlab
MHW(1:5,:)
MCS(1:5,:)
```

The properties `mhw_onset` and `mhw_end` are in a strange format. This is due to the fact that they are originally constructed in numeric format. We could change it to date format by following steps.

```matlab
datevec(num2str(MHW.mhw_onset(1:5)),'yyyymmdd') % vector
datestr(datevec(num2str(MHW.mhw_onset(1:5)),'yyyymmdd')) % string
datenum(num2str(MHW.mhw_onset(1:5)),'yyyymmdd') % number
```

Visualizing MHW/MCS time series
-------------

In this section we use `event_line` to visualize MHW/MCS events in grid (1,2). Firstly, let’s have a look at MHW time series during Sep 2015 to Apr 2016 in this loc.

```matlab
% Have a look of MHW events in grid (1,2) from Sep 2015 to Apr 2016
figure('pos',[40 40 1160 530],'color','w');
event_line(sst_full,MHW,mclim,m90,[1 2],1982,[2015 9 1],[2016 5 1],...
    'Color',[.92 .23 .13],'Alpha',0.45,'LineWidth',3,'FontSize',20);
set(findobj(gca,'type','line','color',[0 1 0]),'color',[.05 .53 .31]);
set(gca,'box','on','linewidth',3,'fontweight','bold','tickdir','in',...
    'position',[.08 .21 .875 .675],'xtick',datenum(2015,9:17,1));
datetick('x','mmm yy','keeplimits','keepticks');
ylabel('SST (^{o}C)','fontsize',20,'fontweight','bold');
title('Marine heatwaves off eastern Tasmania (2015-2016)','fontsize',27,'fontweight','bold');
s=legend('orientation','horizontal','box','off','fontsize',20);
s.Units='normalized';
s.Position(1:2)=[.5175-s.Position(3)/2 .023];
```

![MHWs at grid (1,2) off eastern Tasmania, September 2015 to April 2016](../figures/event_mhw.png)

From this plot, we could see that oceanic region off eastern Tasmania in austral summer during 2015/2016 is dominated by intense MHWs, which has been already well discussed in Oliver et al. (2017).

Let's also have a look at MCS time series during 1994.

```matlab
% Have a look of MCS events in grid (1,2) during 1994
figure('pos',[40 40 1160 530],'color','w');
event_line(sst_full,MCS,mclim,m10,[1 2],1982,[1994 1 1],[1994 12 31],'Event','MCS',...
    'Color',[.15 .49 .89],'Alpha',0.45,'LineWidth',3,'FontSize',20);
set(findobj(gca,'type','line','color',[0 1 0]),'color',[.05 .53 .31]);
set(gca,'box','on','linewidth',3,'fontweight','bold','tickdir','in',...
    'position',[.08 .21 .875 .675],'xtick',datenum(1994,1:12,1));
datetick('x','mmm','keeplimits','keepticks');
ylabel('SST (^{o}C)','fontsize',20,'fontweight','bold');
title('Marine cold spells off eastern Tasmania (1994)','fontsize',27,'fontweight','bold');
s=legend('orientation','horizontal','box','off','fontsize',20);
s.Units='normalized';
s.Position(1:2)=[.5175-s.Position(3)/2 .023];
```

![MCSs at grid (1,2) off eastern Tasmania in 1994](../figures/event_mcs.png)

We could see that this year is dominated by four different MCS events, majorly in Jul to Sep.

Mean states and trends
-------------

In this section, we would like to see the mean states and trends of MHW properties (frequency, duration, maximum intensity, mean intensity, cumulative intensity and MHW days). Similar approach has been done by Oliver et al. (2018). Here we use the Statistics and Machine Learning Toolbox for the trends and clustering, the Image Processing Toolbox for identifying events in the daily time series and [M_Map](https://www.eoas.ubc.ca/~rich/map.html) for the maps.

```matlab
% This function could detect mean states and trends for six different
% variables (frequency, mean intensity, maximum intensity, cumulative
% intensity, duration and MHW/MCS days).

metric_used={'Frequency','MeanInt','MaxInt','CumInt','Duration','Days'};

for i=1:6;
    eval(['[mean_' metric_used{i} ',annual_' metric_used{i} ',trend_' metric_used{i} ',p_' metric_used{i} ']=mean_and_trend(MHW,mhw_ts,1993,' '''' 'Metric' '''' ',' 'metric_used{i}' ');'])
end
```

For each metric, we get four outputs, `mean_?`, `annual_?`, `trend_?` and `p_?`, giving the metric over the whole period, annual values, annual trend and a flag for the trend. Here `p_?` is 0 if the confidence limits of the trend have opposite signs and 1 if their product is nonnegative.

What happens to a MHW which starts in December and ends in January? For `Frequency`, [mean_and_trend](../m_mhw/mean_and_trend.m) counts this event once over the whole period and once in each of the two annual counts. See [four ways of assigning events to years](annual_attribution.md).

See if we could plot them. Here we show the mean states in the first row and annual trends in the second row.

```matlab
% plot mean and trend
figure('pos',[10 10 1840 900],'color','w');
m_proj('miller','lon',[min(lon_used(:)) max(lon_used(:))],...
    'lat',[min(lat_used(:)) max(lat_used(:))]);
title_used={'Frequency','Mean intensity','Max intensity','Cum. intensity','Duration','MHW days'};
unit_used={'events/year','^{o}C','^{o}C','^{o}C days','days','days/year'};
unit_trend={'events/year^{2}','^{o}C/year','^{o}C/year','^{o}C days/year','days/year','days/year^{2}'};

for i=1:6;
    eval(['mean_here=mean_' metric_used{i} ';']);
    eval(['t_here=trend_' metric_used{i} ';']);
    yt=[];
    if i==1, yt=[-44 -41 -38]; end
    x_here=.046+.158*(i-1);

    subplot('position',[x_here .60 .148 .348]);
    m_pcolor(lon_used,lat_used,mean_here');
    shading interp
    m_coast('patch',[0.7 0.7 0.7]);
    m_grid('xtick',[],'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',17,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    colormap(jet);
    s=colorbar('southoutside','position',[x_here+.009 .565 .13 .019],...
        'fontsize',16,'fontweight','bold','linewidth',1.8);
    s.Label.String=unit_used{i};
    title(title_used{i},'fontweight','bold','fontsize',22);

    subplot('position',[x_here .124 .148 .348]);
    m_pcolor(lon_used,lat_used,t_here');
    shading interp
    m_coast('patch',[0.7 0.7 0.7]);
    m_grid('xtick',[148 151 154],'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',17,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    colormap(jet);
    s=colorbar('southoutside','position',[x_here+.009 .061 .13 .019],...
        'fontsize',16,'fontweight','bold','linewidth',1.8);
    s.Label.String=unit_trend{i};
    title(['Trend - ' metric_used{i}],'fontweight','bold','fontsize',22);
end
```

![Mean states and annual trends of six MHW metrics off eastern Tasmania](../figures/mean_and_trend.png)

We could see that MHW frequency and MHW days increase over most of the oceanic region off eastern Tasmania.

Grouping MHWs using k-means
-------------

We get so many MHW events. Could we divide them into different groups based on their properties? Let’s try k-means using duration, maximum intensity, mean intensity and cumulative intensity.

```matlab
% Change it to matrix;
MHW_m=MHW{:,:};

% Extract mean, max, cumulative intensity and duration.
MHW_m=MHW_m(:,[3 4 5 7]);

[data_for_k,mu,sd]=zscore(MHW_m);
```

Determination of suitable groups of kmeans is an important step. Here we use a correlation - based method to determine a suitable number of clusters. As more nodes were included, the generated patterns were reconstructed into a dataset with the same size as the original data by duplicating each pattern based on its allocated temporal data. The correlations between these two datasets were then calculated. The final map size of the kmeans was determined as that size at which the correlation tended to a constant.

```matlab
% Here we use the same starting seed to reproduce the example figures.
rng_used=rng;
rng(2026,'twister');
% Determine suitable groups of kmeans cluster.
index_full=[];
cor_full=[];
for i=2:20;
    k=kmeans(data_for_k,i,'Distance','cityblock','maxiter',200);
    k_full=[];
    for j=1:i;
        k_full=[k_full;nanmean(data_for_k(k==j,:))];
    end

    k_cor=k_full(k,:);
    k_cor=k_cor(:);

    [c,p]=corr([data_for_k(:) k_cor]);

    index_full=[index_full;i];
    cor_full=[cor_full;c(1,2)];


end

% Plot correlations and their first difference
figure('pos',[10 10 1320 560],'color','w');
subplot('position',[.085 .16 .393 .72]);
plot(2:20,cor_full,'-o','linewidth',3,'markersize',7,'markerfacecolor',[.05 .42 .70]);
hold on
plot(9*ones(1000,1),linspace(0.6,1,1000),'r--','linewidth',2.5);
xlabel('Number of Groups','fontsize',19,'fontweight','bold');
ylabel('Correlation','fontsize',19,'fontweight','bold');
title('(a) Correlation','fontsize',24,'fontweight','bold');
set(gca,'xtick',[2 5 9 12 16 20],'fontsize',19,'fontweight','bold','linewidth',3,'box','on','tickdir','in');

subplot('position',[.589 .16 .393 .72]);
plot(3:20,diff(cor_full),'-o','linewidth',3,'markersize',7,'markerfacecolor',[.05 .42 .70]);
hold on
plot(9*ones(1000,1),linspace(-0.02,0.14,1000),'r--','linewidth',2.5);
xlabel('Number of Groups','fontsize',19,'fontweight','bold');
ylabel('First difference of Correlation','fontsize',19,'fontweight','bold');
title('(b) First difference of correlation','fontsize',24,'fontweight','bold');
set(gca,'xtick',[3 5 9 12 16 20],'fontsize',19,'fontweight','bold','linewidth',3,'box','on','tickdir','in');
```

![Correlation and its first difference for 2 to 20 groups](../figures/determine_k.png)

From this plot, we could see that when the number of groups reaches 9, the correlation increases to about 0.9. Here we choose 9 groups for the kmeans analysis.

Using 9 groups' kmeans, means and proportion of elements in each group are determined.

```matlab
k=kmeans(data_for_k,9,'Distance','cityblock','maxiter',200);
rng(rng_used);

k_9=[];
prop_9=[];
for i=1:9;
    data_here=data_for_k(k==i,:);
    data_here=nanmean(data_here);
    data_here=data_here.*sd+mu;
    k_9=[k_9;data_here];
    prop_9=[prop_9;nansum(k==i)./size(data_for_k,1)];
end
```

Then plot them using colormap as in section 5 of [an_example.m](an_example.m). The proportions of events in each group are labelled.

![Duration, maximum, mean and cumulative intensity in each of the nine groups](../figures/codebook.png)

From this plot, we could see that 70,097 MHW events are classified into 9 groups by their associated metric. Each group exhibits distinct MHW metrics, e.g. the MHWs in Group 6 are intense (large MaxInt and MeanInt) and long (large Duration and CumInt), accounting for about 1% of all MHWs. Here we fix the random seed so that we could reproduce the groups in this example.

Let's see their associated SST anomaly patterns.

Firstly we need to calculate the SST anomaly (SSTA). The SSTA in each group is calculated by averaging SSTA across all detected MHWs in their associated group.

```matlab
% Their associated SSTA patterns

% Calculate SSTA

time_used=datevec(datenum(1982,1,1):datenum(2016,12,31));
m_d_unique=unique(time_used(:,2:3),'rows');

ssta_full=NaN(size(sst_full));

for i=1:size(m_d_unique,1);
    date_here=m_d_unique(i,:);
    index_here=find(time_used(:,2)==date_here(1) & time_used(:,3)==date_here(2));
    ssta_full(:,:,index_here)=sst_full(:,:,index_here)-nanmean(sst_full(:,:,index_here),3);
end
```

Then we average the SSTA over the days of the MHWs in each group as in [an_example.m](an_example.m).

![SST anomalies during MHWs in each of the nine groups](../figures/sst_9.png)

From these plots, we could see that the oceanic region off eastern Tasmania is anomalously warm during MHWs. The SSTA patterns vary among groups, e.g. we could see large positive SST anomalies during MHWs in Group 6.

More things....
-------------

For more examples and tutorials, please contact <zijie.zhao@utas.edu.au>.

Reference
-------------

Hobday, A.J. et al. (2016). A hierarchical approach to defining marine heatwaves, Progress in Oceanography, 141, pp. 227-238.

Schlegel, R. W., Oliver, E. C. J., Wernberg, T. W., Smit, A. J. (2017). Nearshore and offshore co-occurrences of marine heatwaves and cold-spells. Progress in Oceanography, 151, pp. 189-205.

Oliver, E.C., Benthuysen, J.A., Bindoff, N.L., Hobday, A.J., Holbrook, N.J., Mundy, C.N. and Perkins-Kirkpatrick, S.E., 2017. The unprecedented 2015/16 Tasman Sea marine heatwave. Nature communications, 8, p.16101.

Oliver, E.C., Lago, V., Hobday, A.J., Holbrook, N.J., Ling, S.D. and Mundy, C.N., 2018. Marine heatwaves off eastern Tasmania: Trends, interannual variability, and predictability. Progress in Oceanography, 161, pp.116-130.

Reynolds, Richard W., Thomas M. Smith, Chunying Liu, Dudley B. Chelton, Kenneth S. Casey, Michael G. Schlax, 2007: Daily High-Resolution-Blended Analyses for Sea Surface Temperature. J. Climate, 20, 5473-5496.
