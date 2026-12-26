%% An example about how to apply m_mhw to real-world data
% Here we provide an example about how to apply m_mhw to real-world data.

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
size(sst_full); %size of data
datenum(2016,12,31)-datenum(1982,1,1)+1 % The temporal length is 35 years.

%% 2. Detecting MHWs and MCSs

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

% Have a look of these two data.
MHW(1:5,:);
MCS(1:5,:);

% You could see that the properties `mhw_onset` and `mhw_end` are in a
% strange format. This is due to the fact that they are originally
% constructed in numeric format. We could change it to date format by
% following steps.

datevec(num2str(MHW.mhw_onset(1:5)),'yyyymmdd') % vector
datestr(datevec(num2str(MHW.mhw_onset(1:5)),'yyyymmdd')) % string
datenum(num2str(MHW.mhw_onset(1:5)),'yyyymmdd') % number

%% 3. Visualizing MHW/MCS time series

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

%% 4. Mean states and trends

% Please note that this section requires the toolbox m_map

% Now we would like to know the mean states and annual trends of MHW
% frequency, i.e. how many MHW events would be detected per year and how it
% changes with time.

[mean_freq,annual_freq,trend_freq,p_freq]=mean_and_trend(MHW,mhw_ts,1993,'Metric','Frequency');

% These four outputs separately represent the total mean, annual values,
% annual trend and a flag based on the confidence interval of the trend.

% This function could detect mean states and trends for six different
% variables (frequency, mean intensity, maximum intensity, cumulative
% intensity, duration and MHW/MCS days).

metric_used={'Frequency','MeanInt','MaxInt','CumInt','Duration','Days'};

for i=1:6;
    eval(['[mean_' metric_used{i} ',annual_' metric_used{i} ',trend_' metric_used{i} ',p_' metric_used{i} ']=mean_and_trend(MHW,mhw_ts,1993,' '''' 'Metric' '''' ',' 'metric_used{i}' ');'])
end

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

%% 5. Grouping MHWs using k-means

% We get so many MHWs now.... Could we distinguish them into different
% groups based on their metrics?

% Change it to matrix;
MHW_m=MHW{:,:};

% Extract mean, max, cumulative intensity and duration.
MHW_m=MHW_m(:,[3 4 5 7]);

[data_for_k,mu,sd]=zscore(MHW_m);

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

% Use 9 groups.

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

loc_x=[1.5 1.5 1.5 2.5 2.5 2.5 3.5 3.5 3.5];
loc_y=[1.5 2.5 3.5 1.5 2.5 3.5 1.5 2.5 3.5];
text_used={['1: ' num2str(round(prop_9(1)*100)) '%'],['2: ' num2str(round(prop_9(2)*100)) '%'],['3: ' num2str(round(prop_9(3)*100)) '%'],...
    ['4: ' num2str(round(prop_9(4)*100)) '%'],['5: ' num2str(round(prop_9(5)*100)) '%'],['6: ' num2str(round(prop_9(6)*100)) '%'],...
    ['7: ' num2str(round(prop_9(7)*100)) '%'],['8: ' num2str(round(prop_9(8)*100)) '%'],['9: ' num2str(round(prop_9(9)*100)) '%']};



figure('pos',[10 10 1200 920],'color','w');

h=subplot('position',[.025 .539 .445 .405]);
data_here=k_9(:,1);
data_here=reshape(data_here,3,3);
data_here(:,end+1)=data_here(:,end);
data_here(end+1,:)=data_here(end,:);
pcolor(1:4,1:4,data_here);
set(h,'ydir','reverse');
set(h,'xtick',[],'ytick',[],'box','on','linewidth',2.8,'layer','top');
colormap(jet);
set(findobj(h,'type','surface'),'linewidth',2.4);
for j=1:9
    text(loc_x(j),loc_y(j),text_used{j},'fontsize',21,'horiz','center',...
        'fontweight','bold','backgroundcolor','w','margin',3);
end
colorbar('fontsize',18,'fontweight','bold','linewidth',1.8);
title('(a) Duration (days)','fontsize',24,'fontweight','bold');

h=subplot('position',[.520 .539 .445 .405]);
data_here=k_9(:,2);
data_here=reshape(data_here,3,3);
data_here(:,end+1)=data_here(:,end);
data_here(end+1,:)=data_here(end,:);
pcolor(1:4,1:4,data_here);
set(h,'xtick',[],'ytick',[],'box','on','linewidth',2.8,'layer','top');
set(h,'ydir','reverse');
colormap(jet);
set(findobj(h,'type','surface'),'linewidth',2.4);
for j=1:9
    text(loc_x(j),loc_y(j),text_used{j},'fontsize',21,'horiz','center',...
        'fontweight','bold','backgroundcolor','w','margin',3);
end
colorbar('fontsize',18,'fontweight','bold','linewidth',1.8);
title('(b) Maximum intensity (^{o}C)','fontsize',24,'fontweight','bold');

h=subplot('position',[.025 .043 .445 .405]);
data_here=k_9(:,3);
data_here=reshape(data_here,3,3);
data_here(:,end+1)=data_here(:,end);
data_here(end+1,:)=data_here(end,:);
pcolor(1:4,1:4,data_here);
set(h,'xtick',[],'ytick',[],'box','on','linewidth',2.8,'layer','top');
set(h,'ydir','reverse');
colormap(jet);
set(findobj(h,'type','surface'),'linewidth',2.4);
for j=1:9
    text(loc_x(j),loc_y(j),text_used{j},'fontsize',21,'horiz','center',...
        'fontweight','bold','backgroundcolor','w','margin',3);
end
colorbar('fontsize',18,'fontweight','bold','linewidth',1.8);
title('(c) Mean intensity (^{o}C)','fontsize',24,'fontweight','bold');

h=subplot('position',[.520 .043 .445 .405]);
data_here=k_9(:,4);
data_here=reshape(data_here,3,3);
data_here(:,end+1)=data_here(:,end);
data_here(end+1,:)=data_here(end,:);
[x,y]=meshgrid(1:4,1:4);
pcolor(1:4,1:4,data_here);
set(h,'ydir','reverse');
set(h,'xtick',[],'ytick',[],'box','on','linewidth',2.8,'layer','top');
colormap(jet);
set(findobj(h,'type','surface'),'linewidth',2.4);
for j=1:9
    text(loc_x(j),loc_y(j),text_used{j},'fontsize',21,'horiz','center',...
        'fontweight','bold','backgroundcolor','w','margin',3);
end
colorbar('fontsize',18,'fontweight','bold','linewidth',1.8);
title('(d) Cumulative intensity (^{o}C days)','fontsize',24,'fontweight','bold');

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

sst_1993_2016=ssta_full(:,:,(datenum(1993,1,1):datenum(2016,12,31))-datenum(1982,1,1)+1);
time_used=MHW{:,:};
time_used=time_used(:,1:2);
start_full=datenum(num2str(time_used(:,1)),'yyyymmdd')-datenum(1993,1,1)+1;
end_full=datenum(num2str(time_used(:,2)),'yyyymmdd')-datenum(1993,1,1)+1;


for i=1:9;
    start_here=start_full(k==i);
    end_here=end_full(k==i);

    index_here=[];

    for j=1:length(start_here);
        period_here=start_here(j):end_here(j);
        index_here=[index_here;period_here(:)];
    end

    eval(['sst_' num2str(i) '=nanmean(sst_1993_2016(:,:,index_here),3);'])

end

color_used=hot;
color_used=color_used(end:-1:1,:);
figure('pos',[10 10 1090 1250],'color','w');
m_proj('miller','lon',[min(lon_used(:)) max(lon_used(:))],...
    'lat',[min(lat_used(:)) max(lat_used(:))]);

plot_index=[1 4 7 2 5 8 3 6 9];

for i=1:9;
    x_here=mod(plot_index(i)-1,3);
    y_here=floor((plot_index(i)-1)/3);
    subplot('position',[.072+.283*x_here .045+.32*(2-y_here) .268 .276]);
    eval(['data_here=sst_' num2str(i) ';'])
    m_contourf(lon_used,lat_used,data_here',-3:0.1:3,'linestyle','none');

    xt=[]; yt=[];
    if y_here==2, xt=[148 151 154]; end
    if x_here==0, yt=[-44 -41 -38]; end
    if isfile(fullfile(fileparts(which('m_gshhs_h')),'private','gshhs_h.b'))
        m_gshhs_h('patch',[0 0 0]);
    else
        m_coast('patch',[0 0 0]);
    end
    m_grid('xtick',xt,'ytick',yt,'linestyle','none',...
        'linewidth',3,'fontsize',16,'tickdir','in','ticklen',0.013);
    set(findobj(gca,'type','text'),'fontweight','bold');
    colormap(color_used);
    caxis([0 2]);
    title(['Group (' num2str(i) '): ' num2str(round(prop_9(i)*100)) '%'],...
        'fontsize',24,'fontweight','bold');
end

s=colorbar('position',[.927 .045 .021 .916],'fontsize',17,...
    'linewidth',2,'fontweight','bold');
title(s,'^{o}C','fontsize',19,'fontweight','bold');
