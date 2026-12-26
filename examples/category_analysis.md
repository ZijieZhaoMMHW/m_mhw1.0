MHW Category Analysis
==================================================================

In this template, we provide an example about some initial analysis of MHW category.

Choosing the detection method
-------------

Firstly, let’s start MATLAB in the folder containing [setup_mhw.m](../setup_mhw.m). Here we use pure MATLAB in [category_analysis.m](category_analysis.m). If you would like to use the CPU version, run [build_mhw_cpu](../README.md#build-and-verify-the-cpu-version) once, comment out the `@detect` line and uncomment the `@detect_cpu` line. The default is eight threads. For [one CPU per job](../docs/detection.md#running-several-jobs), add `'NumThreads',1` at the end of the input arguments when calling the CPU function.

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

Detecting MHWs
-------------
Here we detect MHWs during 1993-2016 based on climatologies during 1982-2005.

```matlab
tic
[MHW,mclim,m90,mhw_ts,category_ts] = detector(sst_full,time,dates{:});
toc
```

The last column in the table `MHW` is just the category of the corresponding MHW event.

```matlab
MHW(1:5,end)
```

Here we can see the first 5 MHW events are all assigned to category 1, which is 'moderate' MHW based on Hobday's definition ([Hobday et al., 2018](https://www.jstor.org/stable/26542662)).

Each day of an event, including a joined gap, is assigned the maximum category of that event in `category_ts`.

```matlab
category_ts(1,1,datenum(1993,4,20)-datenum(1993,1,1)+1)
```

Here we can see there is a category-1 MHW at Apr/20/1993 in x1 y1 location.

Frequency of MHWs for each category
-------------
Here we use `bwlabel` from the Image Processing Toolbox to count events in each category. We identify ocean grid points from the SST so that we also include grid points with no MHWs.

```matlab
idx=time>=dates{3} & time<=dates{4};
ocean_index=any(~isnan(sst_full(:,:,idx)),3);
[ix,iy]=find(ocean_index);
MHW_loc=[ix iy];
freq_category=NaN(32,32,4); %lon - lat - category
for x=1:size(MHW_loc,1)
    ts_here=squeeze(category_ts(MHW_loc(x,1),MHW_loc(x,2),:));
    for c=1:4
        bw=bwlabel(ts_here==c);
        % calculating annual frequency
        freq_category(MHW_loc(x,1),MHW_loc(x,2),c)=nanmax(bw)./(2016-1993+1);
    end
end
```

Mean annual MHW days for each category
-------------
Here we do some initial analysis to get mean annual MHW days for each category.

```matlab
mhwday_category=NaN(32,32,4); %lon - lat - category
for c=1:4
    % calculating annual MHW days
    mhwday_here=nansum(category_ts==c,3);
    mhwday_here(~ocean_index)=nan;
    mhwday_category(:,:,c)=mhwday_here./(2016-1993+1);
end
```

Visualization
-------------
Running this part requires [M_Map](https://www.eoas.ubc.ca/~rich/map.html) and the cmocean toolbox ([Thyng et al., 2016](https://www.jstor.org/stable/24862699))

```matlab
load(fullfile(fileparts(which('mhw_sample')),'..','data','lon_and_lat.mat'));
figure('color','w','pos',[50 50 1460 1060]);
m_proj('miller','lon',[nanmin(lon_used) nanmax(lon_used)],'lat',[nanmin(lat_used) nanmax(lat_used)]);
color_name={'deep','algae','matter','amp'};
title_name={'Moderate','Strong','Severe','Extreme'};
for i=1:4
    subplot('position',[.057+.236*(i-1) .609 .222 .343]);
    m_pcolor(lon_used,lat_used,(freq_category(:,:,i))');
    shading interp
    cmocean(color_name{i});
    m_coast('patch',[0.7 0.7 0.7],'linewidth',2);
    yt=[];
    if i==1, yt=[-44 -41 -38]; end
    m_grid('xtick',[],'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',18,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    s=colorbar('southoutside','position',[.067+.236*(i-1) .579 .202 .016],...
        'fontsize',17,'fontweight','bold','linewidth',1.8);
    s.Label.String='Events/year';
    title(['Frequency - ' title_name{i}],'fontsize',21,'fontweight','bold');

    subplot('position',[.057+.236*(i-1) .132 .222 .343]);
    m_pcolor(lon_used,lat_used,(mhwday_category(:,:,i))');
    shading interp
    cmocean(color_name{i});
    m_coast('patch',[0.7 0.7 0.7],'linewidth',2);
    yt=[];
    if i==1, yt=[-44 -41 -38]; end
    m_grid('xtick',[148 151 154],'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',18,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    s=colorbar('southoutside','position',[.067+.236*(i-1) .070 .202 .016],...
        'fontsize',17,'fontweight','bold','linewidth',1.8);
    s.Label.String='Days/year';
    title(['MHW days - ' title_name{i}],'fontsize',21,'fontweight','bold');
end
```

![Annual frequency and MHW days from moderate to extreme MHWs](../figures/mhw_category.png)
