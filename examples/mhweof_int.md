EOF analysis on MHW cumulative intensity
==================================================================

In this template, we provide an example about performing EOF analysis on MHW cumulative intensity

Choosing the detection method
-------------

Firstly, let’s start MATLAB in the folder containing [setup_mhw.m](../setup_mhw.m). Here we only need [the daily intensity `mhw_ts`](../docs/detection.md#daily-intensity-without-an-event-table). We use pure MATLAB in [mhweof_int.m](mhweof_int.m). If you would like to use the CPU version, run [build_mhw_cpu](../README.md#build-and-verify-the-cpu-version) once, comment out the `@detects` line and uncomment the `@detects_cpu` line. The default is eight threads. For [one CPU per job](../docs/detection.md#running-several-jobs), add `'NumThreads',1` at the end of the input arguments when calling the CPU function.

```matlab
setup_mhw
detector = @detects;       % Pure MATLAB
% detector = @detects_cpu; % CPU (C++), up to eight threads
```

Loading data
-------------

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
Here we detect MHWs during 1982-2016 based on climatologies during 1982-2005.

```matlab
tic
dates{3} = time(1);  % use the full record for the EOF analysis
mhw_ts = detector(sst_full,time,dates{:});
toc
```

Preparing EOF data
-------------
We first need to get the annual MHW cumulative intensity

```matlab
% Generating date matrix
date_used=datevec(datenum(1982,1,1):datenum(2016,12,31));

% Use SST so that an ocean grid point with no MHWs has zero cumulative intensity
idx=time>=dates{3} & time<=dates{4};
land_index=all(isnan(sst_full(:,:,idx)),3);

% Annual MHW cumulative intensity
mhwint=NaN(32,32,2016-1982+1);
for i=1982:2016
    idx_here=date_used(:,1)==i;
    d_here=sum(mhw_ts(:,:,idx_here),3,'omitnan');
    d_here(land_index)=nan;
    mhwint(:,:,i-1982+1)=d_here;
end
```

Performing EOF manually
-------------
Then we perform EOF analysis on annual cumulative MHW intensity `mhwint`.

```matlab
% EOF - manual
[lat2,~]=meshgrid(lat_used,lon_used);
% weighted by spatial grid
data=mhwint.*sqrt(cosd(repmat(lat2,1,1,35)));
% reshape from 3d to 2d
data=(reshape(data,size(mhw_ts,1)*size(mhw_ts,2),35))';
% get rid of land data
data=data(:,~land_index);
% remove linear trend
F=detrend(data,1);
% remove mean
F=detrend(F,0);
% calculating cov matrix
C=F'*F;
% performing EOF analysis
[EOFs,D]=eig(C);
PCs=EOFs'*F';

D=diag(D);
D=D./nansum(D);
```

`EOFs` is the spatial EOF patterns, `PCs` is the corresponding principal component time series, and `D` is the corresponding explained variance.
Then we identify the first EOF pattern and its corresponding explained variance.

```matlab
[Ds,i]=sort(D,'descend');
EOF1=EOFs(:,i(1));
PC1=PCs(i(1),:);
Ds(1:2)
```

Here we can see the first EOF pattern explains 61.38% of total variance,  while the second EOF pattern only explains 8.72%. Therefore, we only focus on the first EOF pattern here.
Then we put the EOF pattern back on the original grid and normalize the PC time series.

```matlab
sEOF1=NaN(size(mhw_ts,1)*size(mhw_ts,2),1);
sEOF1(~land_index)=EOF1;
sEOF1=reshape(sEOF1,size(mhw_ts,1),size(mhw_ts,2));

sEOF1=sEOF1.*nanstd(PC1);
PC1=PC1./nanstd(PC1);
```

Visualization
-------------
Here we do a simple visualization of the first EOF mode and its corresponding PC time series using [M_Map](https://www.eoas.ubc.ca/~rich/map.html).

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
colormap(m_colmap('blue'));
caxis([-90 -10]);
s=colorbar('position',[.808 .405 .03 .53],'fontsize',19,'fontweight','bold','linewidth',1.8);
s.Label.String='^{o}C \cdot days';
title(sprintf('EOF1: %.2f%%',100*Ds(1)),'fontsize',26,'fontweight','bold');

subplot('position',[.13 .105 .805 .205]);
plot(1:35,PC1,'color',[.80 .18 .10],'linewidth',3.5);
set(gca,'xtick',[1:5:31 35],'xticklabels',[1982:5:2012 2016]);
xlabel('Year','fontname','consolas');
ylabel('PC1','fontname','consolas');
xlim([1 35]);
set(gca,'fontsize',19,'fontweight','bold','linewidth',3,'box','on','tickdir','in');
title(sprintf('PC1: %.2f%%',100*Ds(1)),'fontsize',26,'fontweight','bold');
```

![First EOF and PC of cumulative intensity during 1982-2016](../figures/mhweof_b.png)

Here we encounter the classical EOF issue, which leads to EOF and PC patterns that are exactly the opposite of what you would normally expect to see. Keep in mind that the original data can be reconstructed as the product of EOF and PC, so changing the sign of EOF and PC at the same time will not bother the reconstruction of the original data. Here we do so.

```matlab
figure('color','w','pos',[50 50 780 960]);
subplot('position',[.120 .405 .72 .53]);
m_proj('miller','lon',[nanmin(lon_used) nanmax(lon_used)],'lat',[nanmin(lat_used) nanmax(lat_used)]);
m_pcolor(lon_used,lat_used,-sEOF1');
shading interp
m_coast('patch',[0.7 0.7 0.7],'linewidth',2);
m_grid('xtick',148:2:154,'ytick',-44:2:-38,'linestyle','none',...
    'linewidth',3,'fontsize',18,'tickdir','in','ticklen',0.015);
set(findobj(gca,'type','text'),'fontweight','bold');
colormap(m_colmap('jet'));
caxis([10 90]);
s=colorbar('position',[.808 .405 .03 .53],'fontsize',19,'fontweight','bold','linewidth',1.8);
s.Label.String='^{o}C \cdot days';
title(sprintf('EOF1: %.2f%%',100*Ds(1)),'fontsize',26,'fontweight','bold');

subplot('position',[.13 .105 .805 .205]);
plot(1:35,-PC1,'color',[.80 .18 .10],'linewidth',3.5);
set(gca,'xtick',[1:5:31 35],'xticklabels',[1982:5:2012 2016]);
xlabel('Year','fontname','consolas');
ylabel('PC1','fontname','consolas');
xlim([1 35]);
set(gca,'fontsize',19,'fontweight','bold','linewidth',3,'box','on','tickdir','in');
title(sprintf('PC1: %.2f%%',100*Ds(1)),'fontsize',26,'fontweight','bold');
```

![First EOF and PC of cumulative intensity after changing both signs](../figures/mhweof_a.png)

The first EOF mode based on cumulative intensity resembles the output from [annual MHW days](../examples/mhweof.md), which is kind of reasonable as suggested by previous literature.
