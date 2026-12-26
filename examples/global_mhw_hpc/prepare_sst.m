function prepare_sst(source,folder,years)
%PREPARE_SST Read each daily OISST file once and keep the original int16 SST.
% Here we divide the global grid into 32 by 16 blocks of 45 by 45 points.
% The days of each block are next to one another in the output file.

for y=years
    t=datenum(y,1,1):datenum(y,12,31);
    file=fullfile(folder,'sst',sprintf('sst_%d.bin',y));
    if isfile(file) && isfile([file '.mat']), continue, end
    timer=tic;
    sst=zeros(1440,720,length(t),'int16');
    for i=1:length(t)
        nc=fullfile(source,['sst_subset_' datestr(t(i),'yyyymmdd') '.nc']);
        sst(:,:,i)=read_sst(nc,t(i));
    end
    % Save one calendar year at a time, longitude first.
    sst=permute(reshape(sst,45,32,45,16,[]),[1 3 5 2 4]);
    f=fopen([file '.part'],'w','ieee-le');
    assert(f>=0,'Cannot open %s',file)
    n=fwrite(f,sst,'int16');
    status=fclose(f);
    assert(n==numel(sst) && status==0,'Incomplete SST file for %d',y)
    movefile([file '.part'],file);
    clear sst
    seconds=toc(timer);
    save([file '.mat'],'t','seconds','source');
    fprintf('%d, %d days, %.2f s\n',y,length(t),seconds);
end
end

function temp=read_sst(file,t)
nc=netcdf.open(file,'NOWRITE');
closer=onCleanup(@()netcdf.close(nc)); %#ok<NASGU>
get=@(name) netcdf.getVar(nc,netcdf.inqVarID(nc,name));
id=netcdf.inqVarID(nc,'sst');
att=@(name) netcdf.getAtt(nc,id,name);
lon=get('lon');
lat=get('lat');
timeid=netcdf.inqVarID(nc,'time');
assert(isequal(double(lon(:)),(.125:.25:359.875)') && ...
    isequal(double(lat(:)),(-89.875:.25:89.875)'), 'Check coordinates in %s',file)
assert(startsWith(netcdf.getAtt(nc,timeid,'units'),'days since 1978-01-01') && ...
    floor(double(get('time')))==t-datenum(1978,1,1),'Check time in %s',file)
temp=get('sst');
assert(isa(temp,'int16') && isequal(size(temp),[1440 720]) && ...
    att('_FillValue')==-999 && abs(double(att('scale_factor'))-.01)<1e-9 && ...
    att('add_offset')==0,'Check SST in %s',file)
assert(all(temp(:)==-999 | (temp(:)>=-300 & temp(:)<=4500)),'Check SST range in %s',file)
end
