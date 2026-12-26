function plan_blocks(folder)
%PLAN_BLOCKS Balance the work using ocean coverage on the first day.
file=fullfile(folder,'sst','sst_1982.bin');
f=fopen(file,'r','ieee-le');
assert(f>=0)
closer=onCleanup(@()fclose(f)); %#ok<NASGU>
first=fread(f,[45*45 512],'2025*int16=>int16',2*45*45*364);
assert(isequal(size(first),[2025 512]))
[~,id]=sort(sum(first~=-999,1),'descend');
% Reverse alternate rows of the work list for both 64 and 8 tasks.
id=reshape(id,64,[]);
id(:,2:2:end)=flipud(id(:,2:2:end));
order=id(:)';
assert(isequal(sort(order),1:512))
save(fullfile(folder,'blocks.mat'),'order')
end
