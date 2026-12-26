function plot_global_mhw(folder)
%PLOT_GLOBAL_MHW Have a look at the mean MHW properties from 1982 to 2023.
% Here we use M_Map to plot the results saved by merge_results.
if nargin<1, folder=getenv('MHW_DIR'); end
load(fullfile(folder,'global_stats.mat'),'lon','lat','freq','dur','intensity','days')

%% 1. MHW frequency, duration, intensity and days
fields={freq,dur,intensity,days};
titles={'(a) Annual MHW frequency','(b) Mean MHW duration',...
        '(c) Mean MHW intensity','(d) Annual MHW days'};
units={'Events/year','Days','\circC','Days/year'};
% Values outside the colour scale use its two end colours.
ticks={1:.5:3.5,5:5:35,0:.5:3,15:10:65};
figure('color','w','pos',[20 20 1660 864],...
    'defaultAxesFontUnits','pixels','defaultTextFontUnits','pixels');
for i=1:4
    x=.045+.496*mod(i-1,2);
    y=.555-.484*floor((i-1)/2);
    ax=subplot('position',[x y .390 .375]);
    m_proj('equidistant cylindrical','lon',[0 360],'lat',[-89.999 89.999]);
    % The original 0.25 degree grid is regular in this projection.
    [xx,yy]=m_ll2xy(lon([1 end]),lat([1 end]));
    p=imagesc(xx,yy,fields{i}');
    set(p,'alphadata',isfinite(fields{i}'))
    set(gca,'ydir','normal');
    hold on
    m_coast('patch',[.74 .74 .74],'edgecolor',[.20 .20 .20],'linewidth',.75);
    m_grid('xtick',60:60:300,'ytick',-60:30:60,'linestyle','none',...
        'linewidth',3,'fontsize',18,'tickdir','in','ticklen',.012);
    set(findobj(gca,'type','text'),'fontweight','bold')
    colormap(ax,m_colmap('jet',256))
    caxis(ticks{i}([1 end]))
    s=colorbar('position',[x+.399 y .010 .375],'fontsize',18,...
        'fontweight','bold','linewidth',1.6);
    s.Ticks=ticks{i};
    labels=cellstr(num2str(ticks{i}', '%g'));
    labels=strtrim(labels);
    if ticks{i}(1)>0, labels{1}=['≤' labels{1}]; end
    labels{end}=['≥' labels{end}];
    s.TickLabels=labels;
    s.Label.String=units{i};
    s.Label.FontWeight='bold';
    title(titles{i},'fontsize',28,'fontweight','bold')
end

%% 2. Saving the figure
set(gcf,'PaperPositionMode','auto','InvertHardcopy','off');
print(gcf,fullfile(folder,'global_mhw.png'),'-dpng','-r144')
end
