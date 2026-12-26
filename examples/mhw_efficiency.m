function times = mhw_efficiency(includeCPU,repeats)
%MHW_EFFICIENCY Compare table and cell outputs using the Tasman SST example.
% mhw_efficiency() times detect and detectc in pure MATLAB.
% Run build_mhw_cpu once, then use mhw_efficiency(true) to include
% detect_cpu and detectc_cpu with both eight and one thread.
% The optional second argument sets the number of timed runs (default 5).
if nargin<1, includeCPU=false; end
if nargin<2, repeats=5; end
validateattributes(repeats,{'numeric'},{'scalar','positive','integer'});
[sst,t,dates] = mhw_sample();
args = [{sst,t} dates];
methods = {@detect,@detectc};
options = {{},{}};
if includeCPU
    methods = [methods {@detect_cpu,@detectc_cpu,@detect_cpu,@detectc_cpu}];
    options = [options {{'NumThreads',8},{'NumThreads',8},{'NumThreads',1},{'NumThreads',1}}];
end
n = numel(methods);
names = cellfun(@func2str,methods,'UniformOutput',false);
% Keep the original column names for the default eight-thread calls.
if includeCPU, names(5:6)={'detect_cpu_1','detectc_cpu_1'}; end
% Full warm-up and validation using the selected MATLAB installation.
[ref{1:5}] = detect(args{:});
for i=2:n
    f = methods{i};
    [out{1:5}] = f(args{:},options{i}{:});
    events=out{1};
    if iscell(events)
        g=events.';
        events=array2table(vertcat(g{:}),'VariableNames',ref{1}.Properties.VariableNames);
        clear g
    end
    if ~isequaln(ref{1},events)
        [same,delta]=mhw_event_match(ref{1},events);
        assert(same,'Different events from %s.',names{i});
        fprintf('%s, maximum differences in columns 4 to 7: %s\n',names{i},mat2str(delta,4));
    end
    clear events
    assert(isequaln(ref(2:5),out(2:5)),'Different grids from %s.',names{i});
    clear out
end
fprintf('%d events. Elapsed seconds on %s with MATLAB %s.\n',height(ref{1}),computer,version);
clear ref
seconds = zeros(repeats,n);
for r=1:repeats
    for i=mod((0:n-1)+r-1,n)+1
        f=methods{i};
        timer=tic;
        [out{1:5}] = f(args{:},options{i}{:});
        seconds(r,i)=toc(timer);
        clear out
    end
end
times=array2table(seconds,'VariableNames',names);
disp('Median seconds for five outputs')
if includeCPU, disp('The CPU version uses 8 threads by default. Columns ending in _1 use one thread.'); end
disp(array2table(median(seconds,1),'VariableNames',names));
end
