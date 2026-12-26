%% Four ways to assign marine heatwaves to calendar years
% This example uses the NOAA OI SST V2 data supplied with m_mhw. Run
% addpath('/path/to/m_mhw') first. We use grid point (1,2) off eastern
% Tasmania, as in an_example.m, so individual events can be followed.
% Requires the Statistics and Machine Learning Toolbox.

% Here we use pure MATLAB by default. To use C++ MEX, run build_mhw_mex
% once, comment out the first line below and uncomment the second one.
detector = @detect;       % Pure MATLAB
% detector = @detect_mex; % C++ MEX, up to eight threads

%% 1. Load daily SST at one grid point
example_folder = fileparts(mfilename('fullpath'));
toolbox_folder = fileparts(which('detect'));
data_folder = fullfile(toolbox_folder,'data');
assert(isfile(fullfile(data_folder,'sst_1982.mat')), ...
    'Add the m_mhw root folder to the MATLAB path before running this example.')

time = datenum(1982,1,1):datenum(2016,12,31);
sst = nan(1,1,numel(time));
for y = 1982:2016
    name = sprintf('sst_%d',y);
    data = load(fullfile(data_folder,[name '.mat']),name);
    cube = data.(name);
    days_in_year = datenum(y,1,1):datenum(y,12,31);
    sst(1,1,days_in_year-time(1)+1) = cube(1,2,:);
end
assert(all(isfinite(sst(:))), 'This example assumes complete daily SST at the selected point.')

%% 2. Detect events once, before dividing the record into years
% Use the dates and default detection settings of the original example.
first_day = datenum(1993,1,1);
last_day = datenum(2016,12,31);
[MHW,~,~,mhw_ts] = detector(sst,time,datenum(1982,1,1),datenum(2005,12,31),first_day,last_day);
intensity = reshape(mhw_ts,[],1);  % daily SST minus seasonal climatology on event days
dates = datetime((first_day:last_day)','ConvertFrom','datenum');
day_year = year(dates);
onset = datetime(string(MHW.mhw_onset),'InputFormat','yyyyMMdd');
ending = datetime(string(MHW.mhw_end),'InputFormat','yyyyMMdd');

%% 3. Follow each event across the years it touches
% Keep the full inclusive event interval, including any short gaps joined
% by detect. A fragment can be shorter than five days.
fragments = cell(height(MHW),1);
for e = 1:height(MHW)
    idx = (datenum(onset(e))-first_day+1 : datenum(ending(e))-first_day+1)';
    [peak,offset] = max(intensity(idx));  % first occurrence if the peak is tied
    peak_year = day_year(idx(offset));
    touched = unique(day_year(idx));
    n = numel(touched);
    fragment_days = zeros(n,1);
    fragment_peak = zeros(n,1);
    for j = 1:n
        part = idx(day_year(idx)==touched(j));
        fragment_days(j) = numel(part);
        fragment_peak(j) = max(intensity(part));
    end
    assert(sum(fragment_days)==MHW.mhw_dur(e) && abs(peak-MHW.int_max(e))<1e-6)
    fragments{e} = table(repmat(e,n,1),touched,repmat(year(onset(e)),n,1), ...
        repmat(peak_year,n,1),repmat(MHW.mhw_dur(e),n,1),repmat(peak,n,1), ...
        fragment_days,fragment_peak,'VariableNames',{'Event','Year','StartYear', ...
        'PeakYear','WholeDays','WholePeak','FragmentDays','FragmentPeak'});
end
parts = vertcat(fragments{:});

%% 4. Assign events and calculate annual metrics
% The first three rules use whole-event duration and peak intensity. The
% clipped-year rule uses the duration and peak of each within-year fragment.
rules = ["Start year","Peak year","All touched years","Clipped year"];
membership = {parts.Year==parts.StartYear, parts.Year==parts.PeakYear, ...
              true(height(parts),1), true(height(parts),1)};
years = (year(dates(1)):year(dates(end)))';
contributions = cell(4,1);
annual_by_rule = cell(4,1);
for r = 1:4
    assigned = parts(membership{r},:);
    duration = assigned.WholeDays;
    maximum = assigned.WholePeak;
    if r==4
        duration = assigned.FragmentDays;
        maximum = assigned.FragmentPeak;
    end
    contributions{r} = table(assigned.Event,assigned.Year,repmat(rules(r),height(assigned),1), ...
        duration,maximum,'VariableNames',{'Event','Year','Rule','Duration','MaximumIntensity'});
    frequency = zeros(size(years));
    mean_duration = nan(size(years));
    mean_maximum = nan(size(years));
    for j = 1:numel(years)
        in_year = assigned.Year==years(j);
        frequency(j) = nnz(in_year);
        if any(in_year)
            mean_duration(j) = mean(duration(in_year));
            mean_maximum(j) = mean(maximum(in_year)); % equal weight per assigned unit
        end
    end
    annual_by_rule{r} = table(years,repmat(rules(r),numel(years),1),frequency, ...
        mean_duration,mean_maximum,'VariableNames',{'Year','Rule','Frequency', ...
        'MeanDuration','MeanMaximumIntensity'});
end
annual = vertcat(annual_by_rule{:});       % one row per year and rule
contribution = vertcat(contributions{:});  % one row per assigned event or fragment
assert(isequal(annual_by_rule{3}.Frequency,annual_by_rule{4}.Frequency))
assert(sum(annual_by_rule{1}.Frequency)==height(MHW) && sum(annual_by_rule{2}.Frequency)==height(MHW))

%% 5. Inspect a cross-year event and plot the annual series
% Use the longest event that crosses 1 January at this grid point.
cross_year = find(year(onset)~=year(ending));
[~,longest] = max(MHW.mhw_dur(cross_year));
example_event = cross_year(longest);
fprintf('Event %d: %s to %s (%d days)\n',example_event, ...
    datestr(onset(example_event),'yyyy-mm-dd'),datestr(ending(example_event),'yyyy-mm-dd'), ...
    MHW.mhw_dur(example_event))
disp(contribution(contribution.Event==example_event,:))

% On this fully observed grid point, years with no assigned events have
% frequency zero and undefined mean duration and mean event-maximum intensity.
fig = figure('Color','w','Position',[50 50 1150 935]);
metrics = {'Frequency','MeanDuration','MeanMaximumIntensity'};
units = {'Events per year','Days','Intensity (°C)'};
titles = {'(a) Frequency','(b) Mean duration','(c) Mean event-maximum intensity'};
styles = {'-','--','-',':'};
colours = [.02 .32 .57; .84 .29 .08; .05 .52 .40; .49 .17 .57];
for m = 1:3
    ax = subplot('position',[.105 .093+(3-m)*.298 .865 .226]); hold(ax,'on')
    for r = 1:4
        plot(ax,years,annual_by_rule{r}.(metrics{m}),styles{r}, ...
            'Color',colours(r,:),'LineWidth',3.4,'DisplayName',char(rules(r)));
    end
    title(ax,titles{m},'FontSize',25,'FontWeight','bold')
    ylabel(ax,units{m},'FontSize',18,'FontWeight','bold'); xlim(ax,[years(1) years(end)])
    set(ax,'FontSize',19,'FontWeight','bold','LineWidth',3,'TickDir','in','Box','on')
    if m<3, set(ax,'XTickLabel',[]); end
    if m==1
        lg=legend(ax,'Orientation','horizontal','Box','off','FontSize',19);
        lg.Units='normalized';
        lg.Position(1:2)=[.525-lg.Position(3)/2 .948];
    end
end
xlabel('Year')
exportgraphics(fig,fullfile(example_folder,'annual_attribution.png'),'Resolution',300)
