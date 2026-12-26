function [MHW,mclim,m90,mhw_ts,category_ts,baseline] = mhw_detect_core( ...
    layout,cpuThreads,temp,time,cli_start,cli_end,mhw_start,mhw_end,varargin)
% Shared options, calendar validation and output interface.
% Adapted from m_mhw 1341beb7f2a9. See LICENSE.txt.
% Only the public wrappers choose the output format and detector.
asCells = strcmp(layout,'cell');
seriesOnly = strcmp(layout,'series');
wantA = nargout>=4 || (seriesOnly && nargout<=1);
wantK = nargout>=5;

ip = inputParser;
ip.addParameter('Event','MHW');
ip.addParameter('Threshold',0.9);
ip.addParameter('WindowHalfWidth',5);
ip.addParameter('smoothPercentileWidth',31);
ip.addParameter('minDuration',5);
ip.addParameter('maxGap',2);
ip.addParameter('ClimTemp',temp);
ip.addParameter('ClimTime',time);
ip.addParameter('percentile','matlab');
ip.addParameter('Baseline',[]);
ip.addParameter('BlockSize',1024);
if cpuThreads>0, ip.addParameter('NumThreads',cpuThreads); end
ip.parse(varargin{:});
o = ip.Results;
if cpuThreads>0
    validateattributes(o.NumThreads,{'numeric'}, ...
        {'scalar','real','finite','integer','>=',1,'<=',8,'nonsparse'},mfilename,'NumThreads');
    cpuThreads = double(o.NumThreads);
end
o.Event = validatestring(o.Event,{'MHW','MCS','both'});
o.percentile = validatestring(o.percentile,{'matlab','python'});
if strcmp(o.Event,'both')
    if ismember('Threshold',ip.UsingDefaults), o.Threshold = [0.90 0.10]; end
    validateattributes(o.Threshold,{'numeric'},{'vector','numel',2,'real','>=',0,'<=',1});
    o.Threshold = reshape(o.Threshold,1,2);
    if o.Threshold(1)<=o.Threshold(2)
        error('m_mhw:Threshold','Use [high low], for example [0.9 0.1].');
    end
    isHigh = [true false];
else
    validateattributes(o.Threshold,{'numeric'},{'scalar','real','>=',0,'<=',1});
    isHigh = strcmp(o.Event,'MHW');
end
nTail = numel(isHigh);
% The original detects also accepts zero for an unsmoothed climatology.
if seriesOnly && isequal(o.smoothPercentileWidth,0)
    o.smoothPercentileWidth = 1;
end
for field = {'BlockSize','minDuration','smoothPercentileWidth'}
    validateattributes(o.(field{1}),{'numeric'},{'scalar','integer','positive'},mfilename,field{1});
end
for field = {'WindowHalfWidth','maxGap'}
    validateattributes(o.(field{1}),{'numeric'},{'scalar','integer','nonnegative'},mfilename,field{1});
end
for date = {cli_start,cli_end,mhw_start,mhw_end}
    validateattributes(date{1},{'numeric'},{'scalar','integer','finite'});
end
checkDaily(temp,time);
[nx,ny,~] = size(temp);
np = nx*ny;
thresholdSize = [nx ny 366];
if nTail==2, thresholdSize = [thresholdSize 2]; end
if cli_end < cli_start || mhw_end < mhw_start || mhw_start < time(1) || mhw_end > time(end)
    error('m_mhw:DateRange','Check the two date ranges and coverage of the detection period.');
end
settings = {nx,ny,cli_start,cli_end,o.Event,o.Threshold, ...
    o.WindowHalfWidth,o.smoothPercentileWidth,o.percentile};
cached = ~isempty(o.Baseline);
if cached
    b = o.Baseline;
    if ~isstruct(b) || ~isscalar(b) || ~all(isfield(b,{'settings','mclim','m90'})) || ...
            ~isequal(b.settings,settings) || ~isequal(size(b.mclim),[nx ny 366]) || ...
            ~isequal(size(b.m90),thresholdSize) || ...
            ~all(ismember({'ClimTemp','ClimTime'},ip.UsingDefaults))
        error('m_mhw:Baseline','Check grid, event, dates and threshold settings. Omit ClimTemp and ClimTime when reusing a baseline.');
    end
    mclim = reshape(b.mclim,np,366);
    m90 = reshape(b.m90,np,366,nTail);
else
    checkDaily(o.ClimTemp,o.ClimTime);
    if size(o.ClimTemp,1) ~= nx || size(o.ClimTemp,2) ~= ny
        error('m_mhw:Grid','ClimTemp must have the same spatial size as temp.');
    end
    if cli_end < o.ClimTime(1) || cli_start > o.ClimTime(end)
        error('m_mhw:ClimateRange','ClimTime must overlap the climatology period.');
    end
end

days = (double(mhw_start):double(mhw_end)).';
if seriesOnly
    doy = calendarDays(days);
    ymd = [];
else
    [doy,ymd] = calendarDays(days);
    names = {'mhw_onset','mhw_end','mhw_dur','int_max','int_mean', ...
             'int_var','int_cum','xloc','yloc','category'};
end
if cpuThreads>0
    if ~isfile(fullfile(fileparts(mfilename('fullpath')),['mhw_engine_cpu.' mexext]))
        error('m_mhw:CPUBuild','Run build_mhw_cpu once for this platform, or use detect, detectc or detects.');
    end
    if ~isa(o.Threshold,'double') || (~cached && ~isa(o.ClimTemp,'double'))
        error('m_mhw:CPUInput','Use double baseline data and probabilities for the CPU version. For single baseline data use detect, detectc or detects.');
    end
    % The native engine builds the reference windows and processes both tails.
    w = double(o.WindowHalfWidth);
    if cached
        clim = []; calendar = []; shift = 0;
        cacheC = mclim; cacheQ = m90;
    else
        clim = o.ClimTemp;
        calendar = calendarDays((double(cli_start)-w:double(cli_end)+w).');
        shift = double(cli_start)-w-double(o.ClimTime(1));
        cacheC = []; cacheQ = [];
    end
    python = strcmp(o.percentile,'python');
    p = o.Threshold;
    if ~python, p = (p*100)/100; end
    outputCode = double(asCells) + 2*double(seriesOnly); % table 0, cell 1, series 2
    config = [cpuThreads double(o.BlockSize) double(isHigh(1)) ...
        double(mhw_start)-double(time(1)) shift w double(o.smoothPercentileWidth) ...
        double(o.minDuration) double(o.maxGap) outputCode double(python)];
    out = cell(1,max(1,min(nargout,5)));
    [out{:}] = mhw_engine_cpu(temp,clim,calendar,doy,ymd,p,config,cacheC,cacheQ);
    if seriesOnly
        MHW = out{1}; % mhw_ts for one output, [] for the original syntax
    else
        result = out{1};
        if ~asCells
            for k=1:nTail
                result{k} = array2table(result{k},'VariableNames',names);
            end
        end
        MHW = eventOutput(result);
    end
    if nargout>=2, mclim = out{2}; end
    if nargout>=3, m90 = out{3}; end
    if nargout>=4, mhw_ts = out{4}; end
    if nargout>=5, category_ts = out{5}; end
    if nargout>=6, baseline = struct('settings',{settings},'mclim',mclim,'m90',m90); end
    return
end

% Pure MATLAB computation. No compiler or native library is needed.
if ~cached
    climate = reshape(o.ClimTemp,np,[]);
    w = double(o.WindowHalfWidth);
    [windows,source,offset] = climateWindows(cli_start,cli_end,w,o.ClimTime);
    if nargout>=2, mclim = nan(np,366); end
    if nargout>=3, m90 = nan(np,366,nTail); end
end

temp = reshape(temp,np,[]);
nt = numel(days);
t0 = mhw_start-time(1)+1;
if wantA, mhw_ts = nan(np,nt,nTail); end
if wantK, category_ts = nan(np,nt,nTail); end

blockSize = double(o.BlockSize);
nBlocks = ceil(np/blockSize);
if seriesOnly
    MHW = [];
elseif asCells
    byGrid = cell(np,nTail);
else
    blocks = repmat({zeros(0,10)},nBlocks,nTail);
end
for k = 1:nBlocks
    sites = ((k-1)*blockSize+1:min(np,k*blockSize)).';
    if cached
        c = mclim(sites,:);
        curves = m90(sites,:,:);
    else
        [c,curves] = climateBlock(climate(sites,source),windows,offset,o);
        if nargout>=2, mclim(sites,:) = c; end
        if nargout>=3, m90(sites,:,:) = curves; end
    end
    if seriesOnly && ~wantA, continue; end
    % Each column is a complete series, so no event crosses a block boundary.
    wet = any(any(~isnan(curves),3),2);
    if ~any(wet), continue; end
    sites = sites(wet);
    v = temp(sites,t0:t0+nt-1).';
    c = c(wet,:).';
    for tail = 1:nTail
        q = curves(wet,:,tail).';
        if isHigh(tail)
            hit = v >= q(doy,:);
        else
            hit = v <= q(doy,:);
        end
        [first,last,local] = eventRuns(hit,o.minDuration,o.maxGap);
        if isempty(first)
            continue
        end
        site = sites(local);
        start = first - (local-1)*nt;
        len = last-first+1;
        if ~seriesOnly
            [ix,iy] = ind2sub([nx,ny],site);
            rows = zeros(numel(first),10);
            rows(:,[1:3 8 9]) = [ymd(start),ymd(start+len-1),len,ix,iy];
        end

        % Equal-length events can share one matrix operation per statistic.
        % Avoid padding short events or allocating an events-by-longest matrix.
        for d = unique(len).'
            r = find(len==d);
            t = (0:d-1).' + start(r).';
            daily = (0:d-1).' + first(r).';
            cli = reshape(doy(t),size(t)) + 366*(local(r).'-1);
            a = reshape(v(daily),size(t)) - reshape(c(cli),size(t));
            if ~seriesOnly || wantK
                step = reshape(q(cli),size(t)) - reshape(c(cli),size(t));
                level = max(floor(a./step),[],1,'omitnan');
                level(level>4) = 4;
            end
            if ~seriesOnly
                if isHigh(tail)
                    rows(r,4) = max(a,[],1,'omitnan').';
                else
                    rows(r,4) = min(a,[],1,'omitnan').';
                end
                rows(r,5) = mean(a,1).';
                rows(r,6) = std(a,0,1).';
                rows(r,7) = sum(a,1).';
                rows(r,10) = level.';
            end
            if wantA
                out = (t-1)*np + site(r).' + (tail-1)*np*nt;
                mhw_ts(out) = a;
                if wantK, category_ts(out) = repmat(level,d,1); end
            end
        end
        if seriesOnly, continue; end
        if asCells
            % find() returns columns in site order, then time within each site.
            firstRow = [1;find(diff(site)~=0)+1];
            counts = diff([firstRow;size(rows,1)+1]);
            byGrid(site(firstRow),tail) = mat2cell(rows,counts,10);
        else
            blocks{k,tail} = rows;
        end
    end
end

if ~seriesOnly
    % detect iterates x, then y, then time. MATLAB linear indices vary x first.
    result = cell(1,nTail);
    for tail = 1:nTail
        if asCells
            result{tail} = reshape(byGrid(:,tail),nx,ny);
        else
            rows = sortrows(vertcat(blocks{:,tail}),[8 9 1]);
            result{tail} = array2table(rows,'VariableNames',names);
        end
    end
    MHW = eventOutput(result);
end
if nargout>=2, mclim = reshape(mclim,nx,ny,366); end
if nargout>=3, m90 = reshape(m90,thresholdSize); end
if wantA, mhw_ts = reshape(mhw_ts,nx,ny,nt,nTail); end
if seriesOnly && nargout<=1, MHW = mhw_ts; end
if wantK, category_ts = reshape(category_ts,nx,ny,nt,nTail); end
if nargout >= 6
    baseline = struct('settings',{settings},'mclim',mclim,'m90',m90);
end
end

function MHW = eventOutput(result)
if numel(result)==1
    MHW = result{1};
else
    % Assign separately to keep one struct even for a grid of cells.
    MHW = struct();
    MHW.MHW = result{1};
    MHW.MCS = result{2};
end
end

function checkDaily(x,t)
validateattributes(x,{'single','double'},{'real','nonempty','nonsparse'},mfilename,'temperature');
validateattributes(t,{'numeric'},{'vector','real','integer','finite','nonempty'});
if ndims(x)>3 || size(x,3)~=numel(t) || any(diff(t(:))~=1)
    error('m_mhw:Time','Use contiguous daily datenums with one temperature slice per day. Fill gaps with NaN.');
end
end

function [doy,ymd] = calendarDays(days)
v = datevec(days);
% Map every month/day to a leap year, keeping 60 free for 29 February.
before = [0;31;60;91;121;152;182;213;244;274;305;335];
doy = before(v(:,2))+v(:,3);
if nargout>1, ymd = 10000*v(:,1)+100*v(:,2)+v(:,3); end
end

function [windows,src,pad] = climateWindows(a,b,w,time)
% Only centers in [a,b] count. Samples can extend into the two shoulders.
doy = calendarDays((a:b).');
windows = cell(366,1);
for day = [1:59 61:366]
    centers = find(doy==day)+w;
    idx = reshape((-w:w).' + centers.',1,[]);
    if 2*w>=365
        idx = unique(idx);
        outside = idx<=w | idx>w+numel(doy);
        ext = idx(outside);
        idx = setdiff(idx,ext(calendarDays(a-w-1+ext.')==day));
    end
    windows{day} = idx;
end
pad = max(0,[time(1)-(a-w),b+w-time(end)]);
src = max(a-w-time(1)+1,1):min(b+w-time(1)+1,numel(time));
end

function [meanField,threshold] = climateBlock(x,windows,pad,o)
meanField = nan(size(x,1),366);
nTail = numel(o.Threshold);
threshold = nan(size(x,1),366,nTail);
wet = any(~isnan(x),2);
if ~any(wet), return; end
% Pad only this spatial block and preserve chronological sample order.
if any(pad)
    data = nan(nnz(wet),size(x,2)+sum(pad),'like',x);
    data(:,pad(1)+(1:size(x,2))) = x(wet,:);
elseif all(wet)
    data = x;
else
    data = x(wet,:);
end
c = nan(nnz(wet),366);
useMatlab = strcmp(o.percentile,'matlab');
q = nan(nnz(wet),366,nTail);
for day = [1:59 61:366]
    idx = windows{day};
    if isempty(idx), continue; end
    samples = data(:,idx);
    c(:,day) = mean(samples,2,'omitnan');
    if useMatlab
        % A vector of probabilities lets both tails share a single sort.
        values = quantile(samples,o.Threshold,2);
    else
        values = pythonPercentile(samples,o.Threshold);
    end
    q(:,day,:) = reshape(values,[],1,nTail);
end
c(:,60) = mean(c(:,[59 61]),2,'omitnan');
q(:,60,:) = mean(q(:,[59 61],:),2,'omitnan');
% Retain the same three-year input to smoothdata for numerical compatibility.
c = smoothdata([c c c],2,'movmean',o.smoothPercentileWidth);
meanField(wet,:) = c(:,367:732);
q = smoothdata([q q q],2,'movmean',o.smoothPercentileWidth);
threshold(wet,:,:) = q(:,367:732,:);
end

function q = pythonPercentile(x,p)
% As in detect, interpolate at 1+(n-1)*p, grouping by valid sample count.
x = sort(x.',1,'ascend','MissingPlacement','last');
n = sum(~isnan(x),1);
q = nan(numel(n),numel(p));
q(n==1,:) = repmat(x(1,n==1).',1,numel(p));
for count = unique(n(n>1))
    keep = n==count;
    vals = interp1((1:count).',x(1:count,keep),1+(count-1)*p(:));
    q(keep,:) = reshape(vals,numel(p),[]).';
end
end

function [first,last,local] = eventRuns(hit,minDuration,maxGap)
nt = size(hit,1);
edge = diff(int8([false(1,size(hit,2));hit;false(1,size(hit,2))]),1,1);
[s,g] = find(edge==1);
[e,~] = find(edge==-1);
e = e-1;
% Match the original trigger loop, which skips a final-day-only onset.
use = e-s+1>=minDuration & s~=nt;
s = s(use); e = e(use); g = g(use);
if isempty(s)
    first = []; last = []; local = [];
    return
end
% Filter before joining. Consecutive short gaps form a single event.
cut = diff(g)~=0 | s(2:end)-e(1:end-1)-1>maxGap;
local = g([true;cut]);
first = s([true;cut]) + (local-1)*nt;
last = e([cut;true]) + (local-1)*nt;
end
