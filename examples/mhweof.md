EOF analysis on MHW data
==================================================================

In this template, we provide an example performing EOF analysis on MHW data, focusing on annual MHW days. This example is inspired by results in [Oliver et al. (2018)](https://doi.org/10.1016/j.pocean.2018.02.007).

Choosing the detection method
-------------

Firstly, let’s start MATLAB in the folder containing [setup_mhw.m](../setup_mhw.m). Here we only need [the daily intensity `mhw_ts`](../docs/detection.md#daily-intensity-without-an-event-table). We use pure MATLAB in [mhweof.m](mhweof.m). If you would like to use the CPU version, run [build_mhw_cpu](../README.md#build-and-verify-the-cpu-version) once, comment out the `@detects` line and uncomment the `@detects_cpu` line. The default is eight threads. For [one CPU per job](../docs/detection.md#running-several-jobs), add `'NumThreads',1` at the end of the input arguments when calling the CPU function.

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

Preparing EOF data
-------------
Here we calculate annual MHW days.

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

Then we calculate the annual MHW days.

```matlab
mhwdays=NaN(32,32,2016-1993+1);
for i=1993:2016
    idx_here=date_used(:,1)==i;
    d_here=sum(~isnan(mhw_ts(:,:,idx_here)),3,'omitnan');
    d_here(land_index)=nan;
    mhwdays(:,:,i-1993+1)=d_here;
end
```

`mhwdays` is a 3D data, where each layer indicates spatial MHW days in a particular year during 1993-2016.

Performing EOF analysis
-------------
Here we manually perform EOF analysis on annual MHW days.

Firstly, we weight annual MHW days by the cosine of latitude, as in the original example. The [cumulative intensity example](mhweof_int.md) uses the square root of this weight.

```matlab
[lat2,~]=meshgrid(lat_used,lon_used);
data=mhwdays.*cosd(repmat(lat2,1,1,24));
```

Then, we need to reshape the data from 3d to 2d and get rid of the land data.

```matlab
data=(reshape(data,size(mhw_ts,1)*size(mhw_ts,2),24))';
data=data(:,~land_index);
```

Remove the linear trend and mean from the data.

```matlab
F=detrend(data,1);
F=detrend(F,0);
```

Calculate the covariance matrix

```matlab
C=F'*F;
```

Perform the eigenvalue analysis

```matlab
[EOFs,D]=eig(C);
PCs=EOFs'*F';
D=diag(D);
D=D./nansum(D);
```

`EOFs` is the spatial EOF patterns, `PCs` is the corresponding principal component time series, and `D` is the corresponding explained variance.

Have a look at the first and second EOF mode

```matlab
[Ds,i]=sort(D,'descend');
EOF1=EOFs(:,i(1));
PC1=PCs(i(1),:);
Ds(1:2)
```

Here we can see the first EOF mode explains 56.38% of total variance, while the second EOF mode explains only 8.69%. Therefore, we only focus on the first EOF mode here.

For visualization, we need to put the EOF back on the original grid.

```matlab
sEOF1=NaN(size(mhw_ts,1)*size(mhw_ts,2),1);
sEOF1(~land_index)=EOF1;
sEOF1=reshape(sEOF1,size(mhw_ts,1),size(mhw_ts,2));

sEOF1=sEOF1.*nanstd(PC1);
PC1=PC1./nanstd(PC1);
```

Simple Visualization
-------------
Here we visualize the first EOF mode using [M_Map](https://www.eoas.ubc.ca/~rich/map.html).

```matlab
figure('color','w','pos',[50 50 780 960]);
subplot('position',[.120 .405 .72 .53]);
m_proj('miller','lon',[nanmin(lon_used) nanmax(lon_used)],'lat',[nanmin(lat_used) nanmax(lat_used)]);
m_pcolor(lon_used,lat_used,sEOF1');
shading interp
m_coast('patch',[0.7 0.7 0.7],'linewidth',2);
m_grid('xtick',148:2:154,'ytick',-44:2:-38,'linestyle','none',...
    'linewidth',3,'fontsize',18,'tickdir','in','ticklen',0.015);
set(findobj(gca,'type','text'),'fontweight','bold');
colormap(m_colmap('jet'));
caxis([0 40]);
s=colorbar('position',[.808 .405 .03 .53],'fontsize',19,'fontweight','bold','linewidth',1.8);
s.Label.String='Days/year';
title(sprintf('EOF1: %.2f%%',100*Ds(1)),'fontsize',26,'fontweight','bold');

subplot('position',[.13 .105 .805 .205]);
plot(1:24,PC1,'color',[.80 .18 .10],'linewidth',3.5);
set(gca,'xtick',[1:4:21 24],'xticklabels',[1993:4:2013 2016]);
xlabel('Year','fontname','consolas');
ylabel('PC1','fontname','consolas');
xlim([1 24]);
set(gca,'fontsize',19,'fontweight','bold','linewidth',3,'box','on','tickdir','in');
title(sprintf('PC1: %.2f%%',100*Ds(1)),'fontsize',26,'fontweight','bold');
```

![First EOF and PC of annual MHW days during 1993-2016](../figures/mhweof.png)
