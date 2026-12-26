function check_block(folder,source)
%CHECK_BLOCK Have a look at one block off Tasmania before the global run.
block=142;
[sst,t,ix,iy]=read_block(folder,block);
assert(numel(t)==15340 && any(isfinite(sst(:))))
% Check both endpoints, leap day and the end of the baseline against NetCDF.
for d=[t(1) datenum(2000,2,29) datenum(2012,12,31) t(end)]
    file=fullfile(source,['sst_subset_' datestr(d,'yyyymmdd') '.nc']);
    f=netcdf.open(file,'NOWRITE');
    raw=netcdf.getVar(f,netcdf.inqVarID(f,'sst'));
    netcdf.close(f)
    a=double(single(raw).*single(.01));
    a(raw==-999)=nan;
    assert(isequaln(a(ix,iy),sst(:,:,d-t(1)+1)))
end
addpath('../../m_mhw')
args={sst,t,t(1),datenum(2012,12,31),t(1),t(end)};
a=detect(args{:});
b=detect_cpu(args{:},'NumThreads',1);
c=detect_cpu(args{:},'NumThreads',8);
assert(isequaln(b,c),'Different detect_cpu results with 1 and 8 threads')
fprintf('Block %d, %d events from detect and %d from detect_cpu.\n',block,height(a),height(b))
assert(isequaln(a(:,[1:3 8 9]),b(:,[1:3 8 9])),'Different events')
fprintf('Identical outputs for each of the ten columns\n')
disp(arrayfun(@(i)isequaln(a{:,i},b{:,i}),1:10))
end
