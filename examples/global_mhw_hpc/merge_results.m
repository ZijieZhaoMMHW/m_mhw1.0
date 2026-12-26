function merge_results(folder)
%MERGE_RESULTS Join the 512 blocks and index the event catalogues.
methods={'matlab','cpu1','cpu8'};
pairs=[1 2;1 3;2 3];
lon=.125:.25:359.875;
lat=-89.875:.25:89.875;
properties=nan(1440,720,4);
coverage=false(1440,720);
timing=zeros(512,6,3);
check=zeros(512,22,3);
task=zeros(512,3);
load(fullfile(folder,'blocks.mat'),'order')
for b=1:512
    a=load(fullfile(folder,'comparison',sprintf('block_%03d.mat',b)));
    i=(1:45)+45*mod(b-1,32);
    j=(1:45)+45*floor((b-1)/32);
    assert(~any(coverage(i,j),'all') && all(a.timer(:,1)==b))
    properties(i,j,:)=reshape(a.stats,45,45,4);
    coverage(i,j)=true;
    timing(b,:,:)=reshape(a.timer',1,6,3);
    check(b,:,:)=reshape(a.check',1,22,3);
end
assert(all(coverage(:)))
freq=properties(:,:,1);
dur=properties(:,:,2);
intensity=properties(:,:,3);
days=properties(:,:,4);
save(fullfile(folder,'global_stats.mat'),'lon','lat','freq','dur','intensity','days')
fprintf('%d ocean grid points, %d blocks\n',nnz(isfinite(freq)),size(timing,1))

%% Computing the total and mean time for each method
for k=1:3
    workers=[64 64 8];
    n=workers(k);
    task(order,k)=mod(0:511,n);
    a=timing(:,:,k);
    names={'block','wet_cells','events','read_s','detect_s','write_s'};
    idx=array2table(a,'VariableNames',names);
    idx.task=task(:,k);
    idx.first_row=cumsum(a(:,3))-a(:,3)+1;
    idx.last_row=cumsum(a(:,3));
    writetable(idx,fullfile(folder,[methods{k} '_index.csv']))
    seconds=reshape(sum(a(order,4:6),2),n,[]);
    fprintf('%s, %d MHWs. Mean read, detect, write and longest total across tasks (s)\n',methods{k},sum(a(:,3)))
    disp([sum(a(:,4:6),1)/n max(sum(seconds,2))])
end

%% Comparing the three MHW catalogues
names={'mhw_onset','mhw_end','mhw_dur','int_max','int_mean','int_var','int_cum','xloc','yloc','category'};
f=fopen(fullfile(folder,'agreement.csv'),'w');
assert(f>=0)
closer=onCleanup(@()fclose(f)); %#ok<NASGU>
fprintf(f,'first,second,events_first,events_second,matched,identical_blocks,field,differences,max_abs_delta\n');
for k=1:3
    m=pairs(k,1); n=pairs(k,2);
    u=sum(check(:,1:12,k),1);
    v=max(check(:,13:22,k),[],1);
    for j=1:10
        fprintf(f,'%s,%s,%d,%d,%d,%d,%s,%d,%.17g\n',methods{m},methods{n},...
            sum(timing(:,3,m)),sum(timing(:,3,n)),u(1),u(2),names{j},u(2+j),v(j));
    end
    fprintf('%s and %s, %d matches, %d identical blocks\n',methods{m},methods{n},u(1:2))
end
end
