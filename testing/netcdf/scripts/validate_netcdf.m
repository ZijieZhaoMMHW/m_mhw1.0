function validate_netcdf(nc,dest,dev)
% Same observations for all validation cases. No timing in this function.
oldpath=path;
restore=onCleanup(@()path(oldpath)); %#ok<NASGU>
addpath(fullfile(dev,'m_mhw'),'-begin');
a=ncread(nc,'sst');
t=ncread(nc,'time')+datenum(1982,1,1);
assert(isequal(size(a),[32 32 12784]) && nnz(~isnan(a(:,:,1)))==941);
assert(t(1)==datenum(1982,1,1) && t(end)==datenum(2016,12,31) && all(diff(t)==1));
args={a,t,t(1),datenum(2005,12,31),datenum(1993,1,1),t(end)};
if ~isfolder(dest), mkdir(dest); end
log=fopen(fullfile(dest,'full_outputs.csv'),'w');
assert(log>=0);
closeLog=onCleanup(@()fclose(log)); %#ok<NASGU>
fprintf(log,'percentile,event,layout,threads,warm_count,cold_count,events_equal,clim_equal,threshold_equal,daily_intensity_equal,daily_category_equal,cache_equal\n');
for rule={'matlab','python'}
    for mode={'MHW','MCS','both'}
        opts={'percentile',rule{1},'Event',mode{1}};
        if strcmp(mode{1},'MCS'), opts=[opts {'Threshold',0.1}]; end
        % Compare the objects themselves, including their original row order.
        [ref{1:6}]=detect(args{:},opts{:});
        assert(isequaln(detects(args{:},opts{:}),ref{4}));
        [daily{1:6}]=detects(args{:},opts{:},'BlockSize',317);
        assert(isequaln(daily{1},[]) && isequaln(daily(2:6),ref(2:6)));
        clear daily
        for n=[1 8]
            native=[opts {'NumThreads',n}];
            [out{1:6}]=detect_mex(args{:},native{:});
            compare(log,rule{1},mode{1},'table',n,ref,out);
            clear out
            assert(isequaln(ref{1},detect_mex(args{:},native{:},'Baseline',ref{6})));
            % Daily series have no catalogue. Check them outside the timers.
            assert(isequaln(detects_mex(args{:},native{:}),ref{4}));
            [out{1:6}]=detects_mex(args{:},native{:},'BlockSize',317);
            assert(isequaln(out{1},[]));
            eq=cellfun(@isequaln,ref(2:6),out(2:6));
            assert(all(eq),'Daily outputs changed.');
            fprintf(log,'%s,%s,series,%d,,,,%d,%d,%d,%d,%d\n',rule{1},mode{1},n,eq);
            clear out
        end
        clear ref
        [ref{1:6}]=detectc(args{:},opts{:});
        for n=[1 8]
            [out{1:6}]=detectc_mex(args{:},opts{:},'NumThreads',n,'BlockSize',317);
            compare(log,rule{1},mode{1},'cell',n,ref,out);
            assert(isequaln(out{1},detectc(args{:},opts{:},'Baseline',out{6})));
            clear out
        end
        clear ref
    end
end
end
function compare(log,rule,mode,layout,n,ref,out)
equal=cellfun(@isequaln,ref,out);
warm=0; cold=0;
switch mode
    case 'both'
        warm=count(out{1}.MHW); cold=count(out{1}.MCS);
    case 'MHW'
        warm=count(out{1});
    otherwise
        cold=count(out{1});
end
fprintf(log,'%s,%s,%s,%d,%d,%d,%d,%d,%d,%d,%d,%d\n',rule,mode,layout,n,warm,cold,equal);
fprintf('%s %s %s, %dT, %d warm %d cold, equal [%s]\n',rule,mode,layout,n,warm,cold,num2str(equal));
assert(all(equal),'Native outputs changed.');
end
function n=count(e)
if iscell(e), n=sum(cellfun(@(x)size(x,1),e(:))); else, n=height(e); end
end
