function validate_type7(nc,dest)
%VALIDATE_TYPE7 Compare both CPU output layouts directly with m_mhw1.0 (1341beb).
%   Run setup_mhw and build_mhw_cpu from the repository root.
%   Add testing to the path. Pass the benchmark NetCDF and a directory for the CSV report.
x = ncread(nc,'sst');
t = double(ncread(nc,'time')) + datenum(1982,1,1);
assert(isequal(size(x),[32 32 12784]) && nnz(isfinite(x(:,:,1)))==941);
assert(t(1)==datenum(1982,1,1) && t(end)==datenum(2016,12,31) && all(diff(t)==1));
args = {x,t,t(1),datenum(2005,12,31),datenum(1993,1,1),t(end),'percentile','python'};
ref = {@detect_reference,@detectc_reference};
current = {@detect_cpu,@detectc_cpu};
events = {'MHW','MCS'};
p = [0.90 0.10];
if ~isfolder(dest), mkdir(dest); end
fid = fopen(fullfile(dest,'type7_legacy.csv'),'w');
assert(fid>=0);
closer = onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,['function,event,threads,probability,count,events_equal,clim_equal,' ...
    'threshold_equal,daily_intensity_equal,daily_category_equal\n']);
for k=1:2
    for j=1:2
        opts = {'Event',events{j},'Threshold',p(j)};
        [old{1:5}] = ref{k}(args{:},opts{:});
        if k==1
            n = height(old{1});
        else
            n = sum(cellfun(@(u)size(u,1),old{1}(:)));
        end
        name = func2str(current{k});
        for threads=[1 8]
            [out{1:5}] = current{k}(args{:},opts{:},'NumThreads',threads);
            eq = cellfun(@isequaln,old,out);
            fprintf('%s %s %dT events %d equal %s\n',name,events{j},threads,n,mat2str(eq));
            fprintf(fid,'%s,%s,%d,%.2f,%d,%d,%d,%d,%d,%d\n',name,events{j},threads,p(j),n,eq);
            assert(all(eq),'Output differs from m_mhw1.0 for %s %s',name,events{j});
            clear out
        end
        clear old
    end
end
end
