function compare_results(folder,blocks)
%COMPARE_RESULTS Compare all ten event properties and keep the block statistics.
if nargin<2, blocks=1:512; end
methods={'matlab','mex1','mex8'};
pairs=[1 2;1 3;2 3];
dest=fullfile(folder,'comparison');
if ~isfolder(dest), mkdir(dest); end
for b=blocks(:)'
    for j=1:3
        file=fullfile(folder,methods{j},sprintf('MHW_%03d.mat',b));
        a=load(file);
        assert(a.block==b && strcmp(a.method,methods{j}))
        assert(isequal(a.ix,(1:45)+45*mod(b-1,32)) && isequal(a.iy,(1:45)+45*floor((b-1)/32)))
        if j==1
            wet=a.wet;
        else
            assert(isequal(wet,a.wet))
        end
        e=a.events;
        assert(size(e,2)==10 && all(e(:,8)>=a.ix(1) & e(:,8)<=a.ix(end)) && ...
            all(e(:,9)>=a.iy(1) & e(:,9)<=a.iy(end)))
        assert(all(e(:,1)>=19820101 & e(:,2)<=20231231 & e(:,3)>=5))
        timer(j,:)=readmatrix([file '.csv']); %#ok<AGROW>
        assert(isequal(timer(j,1:3),[b nnz(wet) size(e,1)]))
        events{j}=e; %#ok<AGROW>
    end

    %% 1. Matching the grid points and dates of the events
    for j=1:3
        x=events{pairs(j,1)};
        y=events{pairs(j,2)};
        key=[8 9 1 2];
        same=isequaln(x,y);
        if ~isequal(x(:,key),y(:,key))
            [~,i1,i2]=intersect(x(:,key),y(:,key),'rows');
            x=x(i1,:); y=y(i2,:);
        end
        equal=(x==y) | (isnan(x) & isnan(y));
        delta=abs(x-y);
        delta(equal)=0;
        delta(~isfinite(delta))=inf;
        % Number matched, identical blocks, differences and largest errors.
        check(j,:)=[size(x,1) same sum(~equal,1) max([zeros(1,10);delta],[],1)]; %#ok<AGROW>
    end

    %% 2. Long-term mean MHW properties
    e=events{1};
    site=sub2ind([45 45],e(:,8)-a.ix(1)+1,e(:,9)-a.iy(1)+1);
    assert(all(wet(site)))
    n=accumarray(site,ones(size(site)),[2025 1]);
    days=accumarray(site,e(:,3),[2025 1]);
    intensity=accumarray(site,e(:,5),[2025 1]);
    stats=[n/42 days./n intensity./n days/42];
    stats(~wet(:),:)=nan;
    save(fullfile(dest,sprintf('block_%03d.mat',b)),'timer','check','stats','wet')
end
end
