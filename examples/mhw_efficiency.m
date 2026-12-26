function times = mhw_efficiency(includeMex,repeats)
%MHW_EFFICIENCY Compare table and cell outputs using the Tasman SST example.
% mhw_efficiency() times detect and detectc in pure MATLAB.
% Run build_mhw_mex once, then use mhw_efficiency(true) to include
% detect_mex and detectc_mex in the same comparison.
% The optional second argument sets the number of timed runs (default 5).
if nargin<1, includeMex=false; end
if nargin<2, repeats=5; end
validateattributes(repeats,{'numeric'},{'scalar','positive','integer'});
[sst,t,dates] = mhw_sample();
args = [{sst,t} dates];
methods = {@detect,@detectc};
if includeMex, methods = [methods {@detect_mex,@detectc_mex}]; end
n = numel(methods);
names = cellfun(@func2str,methods,'UniformOutput',false);
% Full warm-up and validation using the selected MATLAB installation.
[ref{1:5}] = detect(args{:});
for i=2:n
    f = methods{i};
    [out{1:5}] = f(args{:});
    if iscell(out{1})
        g = out{1}.';
        assert(isequaln(vertcat(g{:}),table2array(ref{1})));
    else
        assert(isequaln(ref{1},out{1}));
    end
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
        [out{1:5}] = f(args{:});
        seconds(r,i)=toc(timer);
        clear out
    end
end
times=array2table(seconds,'VariableNames',names);
disp('Median seconds for five outputs')
disp(array2table(median(seconds,1),'VariableNames',names));
end
