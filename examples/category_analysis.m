%% An example providing some initial analysis of MHW category (Hobday et al., 2018)

% Here we use pure MATLAB by default. To use the CPU version, run build_mhw_cpu
% once, comment out the first line below and uncomment the second one.
detector = @detect;       % Pure MATLAB
% detector = @detect_cpu; % CPU (C++), up to eight threads

%% 1. Loading data

% Load NOAA OI SST V2 data
[sst_full,time,dates] = mhw_sample();

% This data includes SST in [147-155E, 45-37S] in resolution of 0.25 from
% 1982 to 2016.

load(fullfile(fileparts(which('mhw_sample')),'..','data','lon_and_lat.mat'));

%% 2. Detecting MHWs and corresponding categories

% Here we detect marine heatwaves off eastern Tasmania based on the
% traditional definition of MHWs (Hobday et al. 2016). We detected MHWs
% during 1993 to 2016 for climatologies and thresholds in 1982 to 2005.
tic
[MHW,mclim,m90,mhw_ts,category_ts] = detector(sst_full,time,dates{:});
toc

% The last column in the table `MHW` is just the category of corresponding
% MHW event
MHW(1:5,end)
% Here we can see the first 5 MHW events are all assigned to category 1,
% which is 'moderate' MHW based on Hobday's definition (Hobday et al.,
% 2018).

% The output category_ts is the time series representation of MHW category.
category_ts(1,1,datenum(1993,4,20)-datenum(1993,1,1)+1)
% Here we can see there is a category-1 MHW at Apr/20/1993 in x1 y1
% location

%% 3. Frequency of MHWs for each category
% Here we do some initial analysis to get frequency of MHWs for each category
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

%% 4. Annual MHW days for each category
% Here we do some initial analysis to get annual MHW days for each category
mhwday_category=NaN(32,32,4); %lon - lat - category
for c=1:4
    % calculating annual MHW days
    mhwday_here=nansum(category_ts==c,3);
    mhwday_here(~ocean_index)=nan;
    mhwday_category(:,:,c)=mhwday_here./(2016-1993+1);
end

%% 5. Visualization
% Running this part requires cmocean toolbox (Thyng et al., 2016)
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
