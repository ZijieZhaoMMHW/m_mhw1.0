function MHW=read_catalogue(folder,method,blocks)
%READ_CATALOGUE Read selected spatial blocks into a global event table.
% For example, MHW=read_catalogue(folder,'matlab',142) is off Tasmania.
% The complete table is large. Here we keep the ten original columns.
method=validatestring(method,{'matlab','mex1','mex8'});
validateattributes(blocks,{'numeric'},{'vector','integer','positive','<=',512})
assert(length(unique(blocks))==length(blocks),'Each block should appear once.')
idx=readtable(fullfile(folder,[method '_index.csv']));
values=cell(numel(blocks),1);
for i=1:numel(blocks)
    b=blocks(i);
    a=load(fullfile(folder,method,sprintf('MHW_%03d.mat',b)));
    assert(a.block==b && strcmp(a.method,method) && size(a.events,1)==idx.events(b))
    values{i}=a.events;
end
names={'mhw_onset','mhw_end','mhw_dur','int_max','int_mean','int_var',...
    'int_cum','xloc','yloc','category'};
MHW=array2table(vertcat(values{:}),'VariableNames',names);
end
