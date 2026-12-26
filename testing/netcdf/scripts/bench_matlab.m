function bench_matlab(nc,dest,dev,legacy,prior,runs)
%BENCH_MATLAB Time a single native event output from the same NetCDF.
% Use absolute paths. legacy is the public checkout at 1341beb.
if ~exist(dest,'dir'), mkdir(dest); end
if nargin<6, runs=3; end
saved=path; restore=onCleanup(@()path(saved)); %#ok<NASGU>
% Copy the original code under two unambiguous function names. No algorithm changes.
shadow = tempname(dest);
mkdir(shadow);
for name={'detect','detectc'}
    key=name{1};
    src=fileread(fullfile(legacy,[key '.m']));
    src=regexprep(src,['(=\s*)' key '\('],['$1legacy_' key '('],'once');
    f=fopen(fullfile(shadow,['legacy_' key '.m']),'w');
    assert(f>=0); fprintf(f,'%s',src); fclose(f);
end
% Keep the previous, quantile-only MEX and its private helpers isolated.
% Rename the entry points and helper to avoid MATLAB name caching.
priorShadow=fullfile(shadow,'previous');
mkdir(priorShadow);
mkdir(fullfile(priorShadow,'private'));
for name={'detect_mex','detectc_mex'}
    key=name{1};
    src=fileread(fullfile(prior,[key '.m']));
    src=regexprep(src,['(=\s*)' key '\('],['$1prior_' key '('],'once');
    src=strrep(src,'mhw_detect_core(','prior_mhw_detect_core(');
    f=fopen(fullfile(priorShadow,['prior_' key '.m']),'w');
    assert(f>=0); fprintf(f,'%s',src); fclose(f);
end
core=fileread(fullfile(prior,'private','mhw_detect_core.m'));
f=fopen(fullfile(priorShadow,'private','prior_mhw_detect_core.m'),'w');
assert(f>=0);fprintf(f,'%s',strrep(core,'mhw_detect_core(','prior_mhw_detect_core(')); fclose(f);
copyfile(fullfile(prior,'private',['mhw_quantile_mex.' mexext]),fullfile(priorShadow,'private'));
addpath(shadow,priorShadow,dev,'-begin');
assert(strcmp(which('detect'),fullfile(dev,'detect.m')));
assert(strcmp(which('detectc'),fullfile(dev,'detectc.m')));
assert(strcmp(which('detect_mex'),fullfile(dev,'detect_mex.m')));
assert(strcmp(which('prior_detect_mex'),fullfile(priorShadow,'prior_detect_mex.m')));
fprintf('MATLAB %s %s. Default computational threads: %d\n',version,computer,maxNumCompThreads);
dates={datenum(1982,1,1),datenum(2005,12,31),datenum(1993,1,1),datenum(2016,12,31)};
ids={'old','oldc','pure','purec','part8','part8c','mex8','mex8c','pure7','mex7'};
fns={@legacy_detect,@legacy_detectc,@detect,@detectc,@prior_detect_mex,@prior_detectc_mex,@detect_mex,@detectc_mex,@detect,@detect_mex};
options=repmat({{}},1,numel(ids));
options{end}={'percentile','python'}; options{end-1}=options{end};
[a,t]=loadnc(nc);
assert(isequal(size(a),[32,32,12784]) && nnz(~isnan(a(:,:,1)))==941);
assert(t(1)==dates{1} && t(end)==dates{4} && all(diff(t)==1));
% Warm each entry point on a spatial subset of the same NetCDF.
for k=1:numel(ids)
    fn=fns{k}; opts=options{k};
    e=fn(a(1:3,1:3,:),t,dates{:},opts{:});
end
clear e a t
% Keep the same timer boundaries as the original comparison.
logfile=fullfile(dest,'matlab_times.csv');
f=fopen(logfile,'w');
fprintf(f,'method,run,seconds,events,read_s,equal_all_10_to_old\n');
fclose(f);
for r=1:runs
    % Vary the order between passes. Evaluate the old table first on pass 1.
    order=circshift(1:numel(ids),[0,-3*(r-1)]);
    for k=order
        fn=fns{k}; opts=options{k}; tag=ids{k};
        start=tic;
        [a,t]=loadnc(nc);
        read_s=toc(start);
        e=fn(a,t,dates{:},opts{:});
        secs=toc(start);
        if iscell(e)
            c=e.'; m=vertcat(c{:});
        else
            m=table2array(e);
        end
        m=sortrows(m,[8 9 1 2]);
        if k==1 && r==1, ref=m; end
        exact=isequaln(m,ref);
        if isempty(opts)
            assert(exact,'MATLAB default conventions changed');
        elseif k==numel(ids)
            assert(isequaln(m,checks{numel(ids)-1}),'Type 7 mismatch');
        end
        if r==1
            checks{k}=m; %#ok<AGROW>
            M=array2table(m(:,[8 9 1 2 3 4 10]),'VariableNames',...
                {'x','y','start','end','duration','peak','category'});
            writetable(M,fullfile(dest,[tag '_events.csv']));
        else
            assert(isequaln(checks{k},m),'Inconsistent across repetitions');
        end
        fprintf('%s %d %.6f s, read %.6f s, %d events, exact %d\n',tag,r,secs,read_s,size(m,1),exact);
        f=fopen(logfile,'a');
        fprintf(f,'%s,%d,%.9f,%d,%.9f,%d\n',tag,r,secs,size(m,1),read_s,exact);
        fclose(f);
        clear c m M a e t
    end
end
end

function [a,t]=loadnc(nc)
a=ncread(nc,'sst');
t=ncread(nc,'time')+datenum(1982,1,1);
end
