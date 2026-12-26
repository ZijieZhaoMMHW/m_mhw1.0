function result=report_timings(folder,job)
%REPORT_TIMINGS Elapsed time for the job steps and time spent inside MATLAB.
% Use a fresh run so that every step processes the entire grid.
result=readtable(fullfile(folder,'logs',['time_' num2str(job) '.csv']));
if any(result.existing_blocks>0)
    warning('Some blocks were reused. Skipping the timing comparison.')
    return
end
assert(all(result.tasks.*result.cpus_per_task==64))
for i=1:height(result)
    n=result.tasks(i);
    a=readtable(fullfile(folder,[result.method{i} '_index.csv']));
    assert(isequal(sort(a.block),(1:512)') && numel(unique(a.task))==n)
    % Total up the blocks of each task before taking the mean or maximum.
    seconds=zeros(n,3);
    for j=1:n
        seconds(j,:)=sum(a{a.task==j-1,{'read_s','detect_s','write_s'}},1);
    end
    result.events(i)=sum(a.events);
    result.wet_cells(i)=sum(a.wet_cells);
    result.mean_read_s(i)=mean(seconds(:,1));
    result.mean_detect_s(i)=mean(seconds(:,2));
    result.mean_write_s(i)=mean(seconds(:,3));
    result.max_detect_s(i)=max(seconds(:,2));
    result.max_task_s(i)=max(sum(seconds,2));
end
result.core_hours=result.tasks.*result.cpus_per_task.*result.elapsed_s/3600;
writetable(result,fullfile(folder,'timings.csv'))
end
