%% An example analysing seasonality of MHWs
% Here we provide an example about seasonality of MHWs

% Here we only need the daily MHW intensity (mhw_ts).
% We use pure MATLAB by default. To use the CPU version, run build_mhw_cpu
% once, comment out the first line below and uncomment the second one.
detector = @detects;       % Pure MATLAB
% detector = @detects_cpu; % CPU (C++), up to eight threads

%% 1. Loading data

% Load NOAA OI SST V2 data
[sst_full,time,dates] = mhw_sample();

% This data includes SST in [147-155E, 45-37S] in resolution of 0.25 from
% 1982 to 2016.

load(fullfile(fileparts(which('mhw_sample')),'..','data','lon_and_lat.mat'));

%% 2. Detecting MHWs

% Here we detect marine heatwaves off eastern Tasmania based on the
% traditional definition of MHWs (Hobday et al. 2016). We detected MHWs
% during 1993 to 2016 for climatologies and thresholds in 1982 to 2005.
tic
mhw_ts = detector(sst_full,time,dates{:});
toc

%% 3. Generating monthly and seasonal MHW metrics
% Here we calculate monthly and seasonal MHW metrics including numbers of
% MHW days and mean MHW intensity

% Generating date matrix
date_used=datevec(datenum(1993,1,1):datenum(2016,12,31));

% Determining land index
idx=time>=dates{3} & time<=dates{4};
land_index=all(isnan(sst_full(:,:,idx)),3);

% Monthly
mhwday_month=NaN(size(mhw_ts,1),size(mhw_ts,2),12); % lon-lat-month
mhwint_month=NaN(size(mhw_ts,1),size(mhw_ts,2),12); % lon-lat-month
for i=1:12
    index_used=date_used(:,2)==i;
    mhwday_month(:,:,i)=sum(~isnan(mhw_ts(:,:,index_used)),3,'omitnan')./(2016-1993+1);
    mhwint_month(:,:,i)=mean(mhw_ts(:,:,index_used),3,'omitnan');
end
mhwday_month(repmat(land_index,1,1,12))=nan;
% mhwday_month is the average number of MHW days in each month during
% 1993-2016
% mhwint_month is the average intensity of MHW days in each month during
% 1993-2016

% Seasonal
% Determining austral seasons
% SPR-SON SUM-DJF AUT-MAM WIN-JJA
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
% mhwday_seas is the mean number of MHW days per month in each season during
% 1993-2016
% mhwint_seas (^{o}C) is the average intensity of MHW days in each season during
% 1993-2016

%% 4. Visualizing seasonal MHW metrics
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
