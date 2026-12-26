%% Comparing the time used to detect MHWs off eastern Tasmania
% Here we use the results from the same NetCDF file as in the README.

%% 1. Loading the results
folder=fileparts(fileparts(mfilename('fullpath')));
result=readtable(fullfile(folder,'results','summary.csv'));

% Select the same methods as in the table and sort them from fast to slow.
method_used={
    'mx_standard_8'   'marine-extremes'    'standard, 8 threads'
    'mx_standard_1'   'marine-extremes'    'standard, 1 thread'
    'mx_m_mhw_8'      'marine-extremes'    'm_mhw, 8 threads'
    'mx_m_mhw_1'      'marine-extremes'    'm_mhw, 1 thread'
    'hw3_8'           'heatwave3'          'Gridded, 8 threads'
    'hw3_1'           'heatwave3'          'Gridded, 1 thread'
    'mex8'            'detect_mex'         'Type 5, 8 threads'
    'mex1'            'detect_mex'         'Type 5, 1 thread'
    'mex8c'           'detectc_mex'        'Type 5, 8 threads'
    'mex1c'           'detectc_mex'        'Type 5, 1 thread'
    'mex7'            'detect_mex'         'Type 7, 8 threads'
    'mex7_1'          'detect_mex'         'Type 7, 1 thread'
    'pure'            'detect'             'Type 5, default'
    'pure_1'          'detect'             'Type 5, 1 thread'
    'purec'           'detectc'            'Type 5, default'
    'purec_1'         'detectc'            'Type 5, 1 thread'
    'pure7'           'detect'             'Type 7, default'
    'pure7_1'         'detect'             'Type 7, 1 thread'
    'old'             'm_mhw1.0 detect'    'Type 5, default'
    'old_1'           'm_mhw1.0 detect'    'Type 5, 1 thread'
    'oldc'            'm_mhw1.0 detectc'   'Type 5, default'
    'oldc_1'          'm_mhw1.0 detectc'   'Type 5, 1 thread'
    'oliver'          'marineHeatWaves'    'Oliver, Python'
    'heatwaveR'       'heatwaveR'          'R, per cell'};
[found,idx]=ismember(method_used(:,1),result.method);
assert(all(found) && numel(unique(idx))==height(result),'Check the method names in summary.csv.')
[~,order]=sort(result.median_s(idx));
result=result(idx(order),:);
method_used=method_used(order,:);
n=height(result);

%% 2. Visualizing the median and range of the three runs
% Here we use a logarithmic scale as the time varies by almost three orders of magnitude.
figure('color','w','pos',[20 20 1600 1240],...
    'defaultAxesFontUnits','pixels','defaultTextFontUnits','pixels');
ax=axes('position',[.355 .046 .414 .857]);
hold on
set(ax,'xscale','log','xlim',[.1 200],'xtick',[.1 .3 1 3 10 30 100],...
    'xticklabel',{'0.1','0.3','1','3','10','30','100'},'ytick',[],...
    'ylim',[.5 n+.5],'ydir','reverse','box','on','linewidth',3,...
    'tickdir','in','xminortick','off','fontsize',25,'fontweight','bold');

% The names and times of the current m_mhw functions are in bold.
ink=[.10 .15 .21];
mex_color=[.79 .23 .06];
matlab_color=[.02 .35 .65];
set(ax,'xcolor',ink,'ycolor',ink,'layer','top');
for x=[.3 1 3 10 30 100]
    plot([x x],[.5 n+.5],'-','color',[.83 .86 .89],'linewidth',1.4);
end
for i=1:n
    if startsWith(result.method{i},'mex')
        color_used=mex_color;
        weight='bold';
    elseif startsWith(result.method{i},'pure')
        color_used=matlab_color;
        weight='bold';
    else
        color_used=[.27 .32 .38];
        weight='normal';
    end

    plot([.1 200],[i i],'-','color',[.90 .92 .94],'linewidth',1.5);
    plot([result.min_s(i) result.max_s(i)],[i i],'-','color',color_used,'linewidth',4);
    plot(result.median_s(i),i,'o','markersize',15,'markerfacecolor',color_used,...
        'markeredgecolor',color_used);

    % Label each method, its median time and the number of MHWs detected.
    y_here=1-(i-.5)/n;
    text(-.817,y_here,method_used{i,2},'units','normalized','interpreter','none',...
        'fontsize',28,'fontweight',weight,'color',color_used);
    text(-.375,y_here,method_used{i,3},'units','normalized','interpreter','none',...
        'fontsize',24,'color',ink);
    text(1.306,y_here,sprintf('%.4f',result.median_s(i)),'units','normalized',...
        'horiz','right','fontsize',28,'fontweight',weight,'color',color_used);
    events_here=sprintf('%d,%03d',floor(result.events(i)/1000),mod(result.events(i),1000));
    text(1.52,y_here,events_here,'units','normalized','horiz','right','fontsize',26,'color',ink);
end

text(-.817,1.074,'Marine heatwave detection time','units','normalized',...
    'fontsize',43,'fontweight','bold','color',ink);
text(1.52,1.074,'Median (dot) and range (line) of three runs','units','normalized',...
    'horiz','right','fontsize',25,'color',ink);
text(.5,1.029,'Elapsed time (s, log scale)','units','normalized','horiz','center',...
    'fontsize',28,'fontweight','bold','color',ink);
text(-.817,1.029,'Implementation','units','normalized','fontsize',28,'fontweight','bold','color',ink);
text(-.375,1.029,'Configuration','units','normalized','fontsize',28,'fontweight','bold','color',ink);
text(1.306,1.029,'Median (s)','units','normalized','horiz','right','fontsize',28,'fontweight','bold','color',ink);
text(1.52,1.029,'MHWs','units','normalized','horiz','right','fontsize',28,'fontweight','bold','color',ink);

%% 3. Saving the figure
set(gcf,'PaperPositionMode','auto','InvertHardcopy','off');
print(gcf,fullfile(fileparts(fileparts(folder)),'figures','netcdf_performance.png'),'-dpng','-r144');
