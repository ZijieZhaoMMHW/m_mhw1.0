Analysing monthly and seasonal variability of MHWs
==================================================================

In this template, we provide an example containing simple analysis of monthly and seasonal variability of MHWs

Choosing the detection method
-------------

Firstly, let’s start MATLAB in the folder containing [setup_mhw.m](../setup_mhw.m). Here we only need [the daily intensity `mhw_ts`](../docs/detection.md#daily-intensity-without-an-event-table). We use pure MATLAB in [seasonality.m](seasonality.m). If you would like to use the CPU version, run [build_mhw_cpu](../README.md#build-and-verify-the-cpu-version) once, comment out the `@detects` line and uncomment the `@detects_cpu` line. The default is eight threads. For [one CPU per job](../docs/detection.md#running-several-jobs), add `'NumThreads',1` at the end of the input arguments when calling the CPU function.

```matlab
setup_mhw
detector = @detects;       % Pure MATLAB
% detector = @detects_cpu; % CPU (C++), up to eight threads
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

Detecting MHWs
-------------
Here we detect MHWs during 1993-2016 based on climatologies during 1982-2005.

```matlab
tic
mhw_ts = detector(sst_full,time,dates{:});
toc
```

Generating monthly and seasonal MHW metrics
-------------
Here we calculate monthly and seasonal MHW metrics, including the average number of MHW days and average MHW intensity.

Firstly, generating date vectors

```matlab
date_used=datevec(datenum(1993,1,1):datenum(2016,12,31));
```

The  matrix `date_used` is a date-vector variable, where each row corresponds to the date (year-month-day-hour) of a particular time point during 1993-2016.

Here we identify land from missing SST throughout the detection period. An ocean grid point with SST but no MHWs has zero MHW days.

```matlab
idx=time>=dates{3} & time<=dates{4};
land_index=all(isnan(sst_full(:,:,idx)),3);
```

Then we calculate the monthly average of MHW days and MHW intensity based on data during 1993-2016. This could be easily achieved by using a loop from 1-12.

```matlab
mhwday_month=NaN(size(mhw_ts,1),size(mhw_ts,2),12); % lon-lat-month
mhwint_month=NaN(size(mhw_ts,1),size(mhw_ts,2),12); % lon-lat-month
for i=1:12
    index_used=date_used(:,2)==i;
    mhwday_month(:,:,i)=sum(~isnan(mhw_ts(:,:,index_used)),3,'omitnan')./(2016-1993+1);
    mhwint_month(:,:,i)=mean(mhw_ts(:,:,index_used),3,'omitnan');
end
mhwday_month(repmat(land_index,1,1,12))=nan;
```

`mhwday_month` is the average number of MHW days in each month during 1993-2016, and `mhwint_month` is the average intensity of MHW days in each month during 1993-2016.

Using a comparable approach, it is possible to estimate the seasonal average of both the number of MHW days and the intensity of MHW, with the exception that the seasons need to be clearly defined. Here we define austral seasons as SPR-SON SUM-DJF AUT-MAM WIN-JJA.

```matlab
seas=[9 10 11;...
    12 1 2;...
    3 4 5;...
    6 7 8];
mhwday_seas=NaN(size(mhw_ts,1),size(mhw_ts,2),4); % lon-lat-seasons
mhwint_seas=NaN(size(mhw_ts,1),size(mhw_ts,2),4); % lon-lat-seasons
for i=1:4
    index_used=ismember(date_used(:,2),seas(i,:));
    mhwday_seas(:,:,i)=sum(~isnan(mhw_ts(:,:,index_used)),3,'omitnan')./(3*(2016-1993+1));
    mhwint_seas(:,:,i)=mean(mhw_ts(:,:,index_used),3,'omitnan');
end
mhwday_seas(repmat(land_index,1,1,4))=nan;
```

How many MHW days do we get in a typical summer month? For December, January and February we divide the total number of MHW days by 3 × 24 months. We do the same for the other seasons. Thus `mhwday_seas` gives days per month. For `mhwint_seas` (°C), we average the intensity over all MHW days in each season during 1993–2016.

Simple visualization
-------------
Here we visualize the seasonal variability of MHW metrics using [M_Map](https://www.eoas.ubc.ca/~rich/map.html). We use the same color scale for all four seasons in each row.

```matlab
figure('color','w','pos',[50 50 1420 1000]);
m_proj('miller','lon',[nanmin(lon_used(:)) nanmax(lon_used(:))],'lat',[nanmin(lat_used(:)) nanmax(lat_used(:))]);
name_used={'SPR','SUM','AUT','WIN'};
for i=1:4
    subplot('position',[.060+.236*(i-1) .595 .222 .355]);
    m_pcolor(lon_used,lat_used,(mhwday_seas(:,:,i))');
    shading interp
    m_coast('patch',[0.7 0.7 0.7]);
    yt=[];
    if i==1, yt=[-44 -41 -38]; end
    m_grid('xtick',[],'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',18,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    caxis([0 10]);
    colormap('jet');
    title(['MHW days/month - ' name_used{i}],'fontsize',23,'fontweight','bold');
end
s=colorbar('southoutside','position',[.25 .547 .55 .016],...
    'fontsize',18,'fontweight','bold','linewidth',1.8);
set(s,'ticks',0:1:10);

for i=1:4
    subplot('position',[.060+.236*(i-1) .116 .222 .355]);
    m_pcolor(lon_used,lat_used,(mhwint_seas(:,:,i))');
    shading interp
    m_coast('patch',[0.7 0.7 0.7]);
    yt=[];
    if i==1, yt=[-44 -41 -38]; end
    m_grid('xtick',[148 151 154],'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',18,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    caxis([0 3]);
    colormap('jet');
    title(['Intensity (^{o}C) - ' name_used{i}],'fontsize',23,'fontweight','bold');
end

s=colorbar('southoutside','position',[.25 .046 .55 .016],...
    'fontsize',18,'fontweight','bold','linewidth',1.8);
set(s,'ticks',0:.5:3);
```

![MHW days per month and MHW intensity in the four austral seasons](../figures/mhwseas.png)

The first row of the figure shows the average number of MHW days per month in each season, and the second row is the average intensity of MHW days in each season.
