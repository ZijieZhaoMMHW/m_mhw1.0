function test_series(includeMex)
%TEST_SERIES Check daily intensity without constructing an event catalogue.
if nargin<1, includeMex=false; end
methods={@detects};
if includeMex, methods{end+1}=@detects_cpu; end

% An independent baseline with five annual levels and a leap day.
t=datenum(1999,1,1):datenum(2003,12,31);
years=datevec(t);
c=repmat(reshape(years(:,1)-2001,1,1,[]),2,2,1);
c(2,2,:)=NaN;
u=datenum(2004,2,20):datenum(2004,3,31);
v=zeros(1,1,numel(u));
v(1:5)=2; v(7:11)=4; v(12)=NaN; v(14:18)=10;
v(22:25)=5; v(end-4:end)=3;
x=[v -v; zeros(size(v)) nan(size(v))];
args={x,u,t(1),t(end),u(1),u(end)};
source={'ClimTemp',c,'ClimTime',t};
expected=v;
expected(19:end-5)=NaN;
for rule={'matlab','python'}
    opts={'Event','both','percentile',rule{1},'WindowHalfWidth',0, ...
          'smoothPercentileWidth',1,'BlockSize',3};
    [~,C,Q,A,K,B]=detect(args{:},source{:},opts{:});
    % Include zero and NaN in joined gaps. Drop the isolated four-day run.
    assert(isequaln(A(1,1,:,1),expected) && isequaln(A(1,2,:,2),-expected));
    assert(all(K(1,1,1:18,1)==4) && all(K(1,2,1:18,2)==4));
    assert(all(isnan(A(2,:,:,:)),'all'));
    ref={[],C,Q,A,K,B};
    for i=1:numel(methods)
        fn=methods{i};
        assert(isequaln(fn(args{:},source{:},opts{:}),A));
        for n=2:6
            out=cell(1,n);
            [out{:}]=fn(args{:},source{:},opts{:});
            assert(isequaln(out,ref(1:n)),'%s differs with %d outputs.',func2str(fn),n);
        end
        [~,~,~,mhw_ts]=fn(args{:},opts{:},'Baseline',B);
        assert(isequaln(mhw_ts,A));
        % A single-precision observation can reuse a double baseline.
        s=[{single(x)} args(2:end) opts {'Baseline',B,'maxGap',0}];
        [~,~,~,separate]=detect(s{:});
        assert(isnan(separate(1,1,6,1)) && isequaln(fn(s{:}),separate));
        [empty,raw]=fn(args{:},source{:},'WindowHalfWidth',0,'smoothPercentileWidth',0);
        assert(isempty(empty) && isequaln(raw,C));
        fprintf('PASS %s, %s percentile, daily intensity, gaps, categories and reuse.\n', ...
            func2str(fn),rule{1});
    end
end
end
