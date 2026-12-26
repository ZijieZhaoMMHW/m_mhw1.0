function test_detection()
%TEST_DETECTION Compare the new detector with the frozen original.
old = rng;
cleanup = onCleanup(@()rng(old));
rng(17,'twister');
t = datenum(1999,1,1):datenum(2003,12,31);
x = 15 + randn(3,4,numel(t));
x(2,3,:) = NaN;
x(1,3,1:17:end) = NaN;
x(1,1,end-25:end) = 30;
x(3,4,end-30:end) = 1;
a = {x,t,t(1),t(end),t(1),t(end)};
compare('MHW, missing samples, end padding',a,5);
compare('MCS, cold peak, alternate durations', ...
    [a {'Event','MCS','Threshold',0.1,'minDuration',3,'maxGap',0}],4);
a{1} = single(x); a{2} = t.';
a{3} = t(162); a{4} = t(end-92); a{5} = t(271);
compare('single, interior baseline, column time', ...
    [a {'WindowHalfWidth',3,'smoothPercentileWidth',9,'minDuration',2}],7);
a{1} = x(1:2,1:2,:);
a{1}(2,2,1:9:end) = NaN;
compare('Python percentile with missing values', ...
    [a {'percentile','python','Threshold',0.87,'minDuration',2}],3);
for mode = {'matlab','python'}
    opts = {'percentile',mode{1},'minDuration',2,'BlockSize',3};
    [both,c,q,xs,ks,B] = detect(a{:},opts{:},'Event','both','Threshold',[0.87 0.13]);
    [warm,z,h,ax,kx] = detect(a{:},opts{:},'Threshold',0.87);
    [cold,y,l,ay,ky] = detect(a{:},opts{:},'Event','MCS','Threshold',0.13);
    assert(isequaln({warm,z,h,ax,kx},{both.MHW,c,q(:,:,:,1),xs(:,:,:,1),ks(:,:,:,1)}));
    assert(isequaln({cold,y,l,ay,ky},{both.MCS,c,q(:,:,:,2),xs(:,:,:,2),ks(:,:,:,2)}));
    again = detect(a{:},opts{:},'Event','both','Threshold',[0.87 0.13],'Baseline',B);
    assert(isequaln(again,both),'Dual baseline reuse differs.');
    fprintf('PASS combined MHW and MCS, %s percentiles\n',mode{1});
end
% The reference series has five annual levels. At p=0.9 and width=0,
% the threshold equals 2, including on 29 February after interpolation.
years = datevec(t);
clim = reshape(years(:,1)-2001,1,1,[]);
u = datenum(2004,2,20):datenum(2004,3,31);
v = zeros(1,1,numel(u));
v(1:5) = 2; v(7:11) = 4; v(14:18) = 10; v(12) = NaN;
v(22:25) = 5; v(end-4:end) = 3;
a = {v,u,t(1),t(end),u(1),u(end),'ClimTemp',clim,'ClimTime',t, ...
     'WindowHalfWidth',0,'smoothPercentileWidth',1};
E = compare('independent climate, ties, leap day, merged gaps',a,1);
assert(isequal(E.mhw_dur,[18;5]) && isequal(E.category,[4;1]));
assert(isnan(E.int_mean(1)) && E.int_max(1)==10 && E.mhw_end(1)==20040308);
compare('one-day minimum and isolated final day', ...
    [{reshape(double(3*(mod(1:numel(u),2)==1)),1,1,[])} a(2:end) ...
     {'minDuration',1,'maxGap',0}],1);
[empty,~,~,A,K] = detect(nan(size(v)),a{2:end});
assert(isequal(size(empty),[0,10]) && all(isnan(A(:))) && all(isnan(K(:))));
[~,~,~,~,~,B] = detect(a{:});
changed = {'WindowHalfWidth',0,'smoothPercentileWidth',1,'maxGap',1,'minDuration',4};
[ref{1:5}] = detect_reference(a{:},'maxGap',1,'minDuration',4);
[got{1:5}] = detect(a{1:6},changed{:},'Baseline',B);
assert(isequaln(ref,got),'Reuse after a gap or duration change failed.');
for count = 1:4
    limited = cell(1,count);
    [limited{:}] = detect(a{1:6},changed{:},'Baseline',B);
    assert(isequaln(limited,ref(1:count)),'Unexpected result for %d outputs.',count);
end
fprintf('PASS changed duration and gap, one to five requested outputs\n');
checkError(@()detect(a{1:6},'Baseline',B,'Threshold',0.8), ...
    'm_mhw:Baseline');
bad = u; bad(4) = bad(4)+1;
checkError(@()detect(v,bad,a{3:end}),'m_mhw:Time');
fprintf('PASS empty table, incompatible baseline and irregular time checks\n');
end

function E = compare(label,args,bs)
ref = cell(1,5);
[ref{:}] = detect_reference(args{:});
out = cell(1,5);
[out{:},B] = detect(args{:},'BlockSize',bs);
assert(mhw_event_match(ref{1},out{1}),'Different events for %s',label);
assert(isequaln(ref([3 5]),out([3 5])),'Different thresholds or categories for %s',label);
check_anomaly(ref{2},out{2},[label ' climatology'])
check_anomaly(ref{4},out{4},[label ' daily intensity'])
E = out{1};
[perGrid{1:5}] = detectc(args{:},'BlockSize',bs);
byXY = perGrid{1}.';
assert(isequaln(vertcat(byXY{:}),table2array(E)) && isequaln(out(2:5),perGrid(2:5)));

assert(isequaln(E,detect(args{:},'BlockSize',bs)),'Table-only mismatch');
% Remove external observations on a cache hit. The settings still match.
opts = reshape(args(7:end),2,[]);
opts(:,ismember(opts(1,:),{'ClimTemp','ClimTime'})) = [];
[cached{1:5}] = detect(args{1:6},opts{:},'Baseline',B,'BlockSize',bs);
assert(isequaln(out,cached),'Cached mismatch for %s',label);
fprintf('PASS %s (%d events, all five outputs)\n',label,height(E));
end

function checkError(f,id)
try
    f();
catch err
    assert(strcmp(err.identifier,id),'Unexpected error: %s',err.message);
    return
end
error('Expected error %s',id);
end
