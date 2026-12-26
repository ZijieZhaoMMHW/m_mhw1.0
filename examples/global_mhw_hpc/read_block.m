function [sst,t,ix,iy] = read_block(folder,block)
%READ_BLOCK Read all 42 years for one block of 45 by 45 grid points.
[ix,iy]=ind2sub([32 16],block);
ix=(ix-1)*45+(1:45);
iy=(iy-1)*45+(1:45);
t=(datenum(1982,1,1):datenum(2023,12,31))';
raw=zeros(45,45,length(t),'int16');
i=0;
for y=1982:2023
    nd=datenum(y+1,1,1)-datenum(y,1,1);
    file=fullfile(folder,'sst',sprintf('sst_%d.bin',y));
    f=fopen(file,'r','ieee-le');
    assert(f>=0 && isfile([file '.mat']),'Please prepare %d first',y)
    closer=onCleanup(@()fclose(f));
    assert(fseek(f,2*45*45*nd*(block-1),'bof')==0)
    a=fread(f,45*45*nd,'*int16');
    clear closer
    raw(:,:,i+(1:nd))=reshape(a,45,45,nd);
    i=i+nd;
end
% Apply the original single precision scale factor before converting to double.
sst=double(single(raw).*single(.01));
sst(raw==-999)=nan;
end
