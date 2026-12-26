%% Why can MHWs last longer with little change in mean peak intensity?
% Add the m_mhw root folder to the MATLAB path first. Here we use
% mhw_warming directly, so there is no need to choose a detector.
% This example uses idealised daily SST anomalies, not observed SST.

%% 1. Apply the same warming to three isolated pulses
% The pulse width is fixed. Only the time spent above the threshold changes.
threshold = 1.3;                 % deg C above a fixed climatological mean
width = 20;                      % days
warming = 0:0.05:0.70;
amplitude = [0.4 0.9 1.6];      % illustrative amplitudes in deg C
day = (-60:60)';
pulse = exp(-0.5*(day/width).^2)*amplitude;
cool = pulse;
warm = pulse+warming(end);
days = [sum(cool>threshold); sum(warm>threshold)];
disp(array2table(days,'VariableNames',{'Pulse1','Pulse2','Pulse3'}, ...
    'RowNames',{'Original','Warmed'}))

%% 2. Average over normally distributed amplitudes, not just the three pulses
% The amplitude distribution is unchanged. Follow the original events and
% compare them with all events detected at each new background temperature.
mu = 0.3;
sigma = 0.3;
result = mhw_warming(warming,threshold,width,mu,sigma);
disp(result([1 end],:))

%% 3. Compare peak intensity and duration
fig = figure('Color','w','Position',[40 40 1360 850]);
blue = [0 .38 .65]; orange = [.85 .31 .08]; grey = [.32 .32 .32];
levels = [0 warming(end)];
colours = [blue;orange];
degC = [char(176) 'C'];
for k = 1:2
    ax = subplot('position',[.080+(k-1)*.495 .575 .404 .356]); hold on
    for i = 1:3
        t = day+125*(i-1);
        y = pulse(:,i)+levels(k);
        plot(t,y,'Color',colours(k,:),'LineWidth',3)
        if days(k,i)>=5
            above = t(y>threshold);
            plot([above(1) above(end)],[threshold threshold], ...
                'Color',colours(k,:),'LineWidth',6)
            plot(t(day==0),max(y),'o','MarkerSize',9, ...
                'MarkerEdgeColor',colours(k,:),'MarkerFaceColor',colours(k,:))
        end
    end
    yline(threshold,'--','Threshold','LabelHorizontalAlignment','left', ...
        'Color',grey,'LineWidth',1.6,'FontSize',19)
    xlim([-60 310]); ylim([0 2.6])
    xticks([0 125 250]); xticklabels({'Pulse 1','Pulse 2','Pulse 3'})
    ylabel(['SST anomaly (' degC ')'])
    set(ax,'Box','on','LineWidth',3,'TickDir','in','FontSize',19,'FontWeight','bold')
    if k==1
        title('(a) Original background','FontSize',25,'FontWeight','bold')
    else
        title(sprintf('(b) Background +%.2f %s',levels(k),degC),'FontSize',25,'FontWeight','bold')
    end
end

metrics = {'Peak','Duration'};
titles = {'(c) Mean event peak','(d) Mean duration'};
units = {['Peak intensity (' degC ')'],'Duration (days)'};
for k = 1:2
    ax = subplot('position',[.080+(k-1)*.495 .103 .404 .356]); hold on
    plot(warming,result.(['Original' metrics{k}]),'--','Color',grey,'LineWidth',3)
    plot(warming,result.(metrics{k}),'-o','Color',colours(k,:), ...
        'MarkerFaceColor',colours(k,:),'MarkerSize',6,'LineWidth',3)
    xlim([-0.025 1.025]*warming(end))
    limits = ylim;
    ylim(limits+[-0.08 0.02]*diff(limits))
    xlabel(['Background warming (' degC ')']); ylabel(units{k})
    set(ax,'Box','on','LineWidth',3,'TickDir','in','FontSize',19,'FontWeight','bold')
    title(titles{k},'FontSize',25,'FontWeight','bold')
    legend('Original events','All detected events','Location','northwest', ...
        'FontSize',18,'Box','off')
end
% Optional: exportgraphics(gcf,'analytical_warming.png','Resolution',300)
