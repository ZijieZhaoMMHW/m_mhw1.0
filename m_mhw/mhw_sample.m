function [sst,time,dates] = mhw_sample()
%MHW_SAMPLE Load the 1982-2016 eastern Tasmania SST and example date ranges.
% [sst,time,dates] = mhw_sample(); events = detect(sst,time,dates{:});
folder = fullfile(fileparts(fileparts(mfilename('fullpath'))),'data');
time = datenum(1982,1,1):datenum(2016,12,31);
sst = nan(32,32,numel(time));
for y = 1982:2016
    name = sprintf('sst_%d',y);
    values = load(fullfile(folder,[name '.mat']),name);
    sst(:,:,(datenum(y,1,1):datenum(y,12,31))-time(1)+1) = values.(name);
end
dates = {time(1),datenum(2005,12,31),datenum(1993,1,1),time(end)};
end
