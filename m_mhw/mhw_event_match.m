function [same,delta] = mhw_event_match(a,b)
%MHW_EVENT_MATCH Compare two event tables or two grids of event matrices.
% [same,delta] = mhw_event_match(a,b) compares a single tail in row order.
% delta gives the largest absolute differences in int_max, int_mean,
% int_var and int_cum. For exact equality use isequaln(a,b).
% Different dates, durations, indices, categories or missing values fail.
same=false;
delta=inf(1,4);
if ~isequal(size(a),size(b)), return, end
if istable(a) && istable(b)
    names={'mhw_onset','mhw_end','mhw_dur','int_max','int_mean','int_var',...
        'int_cum','xloc','yloc','category'};
    if ~isequal(a.Properties.VariableNames,b.Properties.VariableNames,names), return, end
    a=a{:,:};
    b=b{:,:};
elseif iscell(a) && iscell(b)
    % Check each location before combining the events.
    if ~all(cellfun(@sameSize,a,b),'all'), return, end
    a=vertcat(a{:});
    b=vertcat(b{:});
    if isempty(a) && isempty(b)
        same=true;
        delta=zeros(1,4);
        return
    end
else
    return
end
key=[1:3 8:10];
if ~isequaln(a(:,key),b(:,key)), return, end
x=a(:,4:7);
y=b(:,4:7);
d=abs(x-y);
d(x==y | (isnan(x) & isnan(y)))=0;
if any(~isfinite(d),'all'), return, end
delta=max([zeros(1,4);d],[],1);
same=all(delta<=[1e-12 1e-12 1e-12 1e-11]);
end

function ok=sameSize(a,b)
ok=isnumeric(a) && isnumeric(b) && ismatrix(a) && isequal(size(a),size(b)) ...
    && (isequal(size(a),[0 0]) || size(a,2)==10);
end
