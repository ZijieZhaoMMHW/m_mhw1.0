function global_mhw(method,folder,blocks)
%GLOBAL_MHW Detect marine heatwaves in the global ocean.
% Each Slurm task reads a different set of blocks. For a local test use
% global_mhw('matlab',folder,1) or global_mhw('mex1',folder,1).
if nargin<1, method=getenv('MHW_METHOD'); end
if nargin<2, folder=getenv('MHW_DIR'); end
if nargin<3
    k=str2double(getenv('SLURM_PROCID'))+1;
    n=str2double(getenv('SLURM_NTASKS'));
    assert(n==64/str2double(getenv('SLURM_CPUS_PER_TASK')) && k>=1 && k<=n)
    assert((n==8 && strcmp(method,'mex8')) || (n==64 && ~strcmp(method,'mex8')))
    a=load(fullfile(folder,'blocks.mat'),'order');
    blocks=a.order(k:n:end);
end
addpath(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'m_mhw'))
method=validatestring(method,{'matlab','mex1','mex8'});
dest=fullfile(folder,method);
if ~isfolder(dest), mkdir(dest); end

%% 1. Choosing the detection method
switch method
    case 'matlab'
        detector=@detect;
        opts={};
    case 'mex1'
        detector=@detect_cpu;
        opts={'NumThreads',1};
    case 'mex8'
        detector=@detect_cpu;
        opts={'NumThreads',8};
end

%% 2. Detecting MHWs from 1982 to 2023
for block=blocks(:)'
    file=fullfile(dest,sprintf('MHW_%03d.mat',block));
    if isfile(file) && isfile([file '.csv']), continue, end
    timer=tic;
    [sst,t,ix,iy]=read_block(folder,block);
    wet=any(~isnan(sst),3);
    read_s=toc(timer);
    timer=tic;
    if any(wet(:))
        MHW=detector(sst,t,datenum(1982,1,1),datenum(2012,12,31),...
            datenum(1982,1,1),datenum(2023,12,31),opts{:});
        detect_s=toc(timer);
        % Here we change the local indices back to global indices.
        MHW.xloc=MHW.xloc+ix(1)-1;
        MHW.yloc=MHW.yloc+iy(1)-1;
        events=table2array(MHW);
        clear MHW
    else
        events=zeros(0,10);
        detect_s=0;
    end
    clear sst
    timer=tic;
    save([file '.part.mat'],'events','ix','iy','wet','method','block','-v6')
    movefile([file '.part.mat'],file);
    write_s=toc(timer);
    f=fopen([file '.part.csv'],'w');
    assert(f>=0)
    fprintf(f,'%d,%d,%d,%.9f,%.9f,%.9f\n',block,nnz(wet),size(events,1),read_s,detect_s,write_s);
    assert(fclose(f)==0)
    movefile([file '.part.csv'],[file '.csv']);
    fprintf('%s block %d, %d MHWs, %.2f s for detection\n',method,block,size(events,1),detect_s);
end
end
