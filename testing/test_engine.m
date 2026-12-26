function test_engine()
%TEST_ENGINE Exercise the compiled pipeline independently of the legacy code.
state=rng; restore=onCleanup(@()rng(state)); %#ok<NASGU>
rng(172,'twister');
t=datenum(1999,1,1):datenum(2003,12,31);
x=14+randn(4,5,numel(t));
x(2,1,1:11:end)=NaN;
x(3,4,:)=NaN;
x(1,2,1:7)=25;
x(2,2,end-7:end)=2;
a={x,t,t(1),t(end),t(31),t(end)};
for method={'matlab','python'}
    opt={'Event','both','Threshold',[0.87 0.13],'percentile',method{1}, ...
        'minDuration',2,'maxGap',3,'BlockSize',11};
    compare([a opt]);
    [E,C,Q,A,K,B]=detect(a{:},opt{:});
    [U,D,P,V,L,F]=detect_mex(a{:},opt{:},'Baseline',B);
    assert(isequaln({E,C,Q,A,K,B},{U,D,P,V,L,F}));
    [~,~,~,~,~,G]=detect_mex(a{:},opt{:});
    assert(isequaln(E,detect(a{:},opt{:},'Baseline',G)));
    for count=1:4
        out=cell(1,count);
        [out{:}]=detect_mex(a{:},opt{:},'Baseline',B);
        ref={E,C,Q,A};
        assert(isequaln(out,ref(1:count)));
    end
    fprintf('PASS native %s dual tails, partial outputs and cross-engine cache\n',method{1});
end
for width=[1 8 33 65 365]
    compare([a {'Event','MCS','Threshold',0.10,'smoothPercentileWidth',width, ...
        'BlockSize',3,'minDuration',2}]);
end
% Independent climatology and a gap that includes a missing day.
years=datevec(t);
clim=reshape(years(:,1)-2001,1,1,[]);
u=datenum(2004,2,20):datenum(2004,3,31);
v=zeros(1,1,numel(u));
v(1:5)=2; v(7:11)=4; v(14:18)=10; v(12)=NaN; v(end-4:end)=3;
b={v,u,t(1),t(end),u(1),u(end),'ClimTemp',clim,'ClimTime',t, ...
   'WindowHalfWidth',0,'smoothPercentileWidth',1};
compare(b);
compare([{single(v)} b(2:end)]);
compare([{reshape(double(3*(mod(1:numel(u),2)==1)),1,1,[])} ...
    b(2:end) {'minDuration',1,'maxGap',0}]);
compare([{nan(size(v))} b(2:end)]);
compare([{nan(size(x))} a(2:end)]);
compare([a {'Threshold',1,'WindowHalfWidth',0,'minDuration',1}]);
compare([a {'Threshold',0,'WindowHalfWidth',0,'minDuration',1}]);
% Baseline extends beyond available data. Adjacent wide windows overlap.
compare([{x(1:2,1:2,:),t.',t(1)-30,t(end)+1,t(1),t(end)} ...
    {'WindowHalfWidth',183,'smoothPercentileWidth',2,'BlockSize',1}]);
fprintf('PASS native windows, missing data, ties, gaps, boundaries and cold spells\n');
end

function compare(args)
[ref{1:6}]=detect(args{:});
[actual{1:6}]=detect_mex(args{:});
for j=1:6
    assert(isequaln(ref{j},actual{j}),'Unexpected native output %d.',j);
end
assert(isequaln(actual{1},detect_mex(args{:})));
assert(isequaln(detectc(args{:}),detectc_mex(args{:})));
end
