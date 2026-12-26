function test_tasman(includeMex)
%TEST_TASMAN Check table, cell and daily outputs and warm/cold joint detection.
[sst,t,dates] = mhw_sample();
a = [{sst,t} dates];
cold = {'Event','MCS','Threshold',0.1};
[H,C,Q,A,K] = detect_reference(a{:});
[L,D,P,U,V] = detect_reference(a{:},cold{:});
assert(height(H)==70097 && height(L)==34414 && isequaln(C,D));
[gridH{1:5}] = detectc_reference(a{:});
[gridL{1:5}] = detectc_reference(a{:},cold{:});
fprintf('Reference: %d warm and %d cold events.\n',height(H),height(L));
tables = {@detect,@detect_cpu};
cells = {@detectc,@detectc_cpu};
series = {@detects,@detects_cpu};
for i=1:1+double(includeMex)
    tableFn = tables{i}; cellFn = cells{i};
    [e,c,q,x,k,b] = tableFn(a{:},'Event','both','BlockSize',317);
    compareEvents(H,e.MHW)
    compareEvents(L,e.MCS)
    assert(isequaln({C,Q,A,K},{c,q(:,:,:,1),x(:,:,:,1),k(:,:,:,1)}));
    assert(isequaln({D,P,U,V},{c,q(:,:,:,2),x(:,:,:,2),k(:,:,:,2)}));
    clear c q x k
    [out{1:5}] = tableFn(a{:});
    assert(isequaln({e.MHW,C,Q,A,K},out));
    [out{1:5}] = tableFn(a{:},cold{:});
    assert(isequaln({e.MCS,D,P,U,V},out));
    assert(isequaln(e.MHW,tableFn(a{:})));
    g = cellFn(a{:},'Event','both','Baseline',b);
    assert(isscalar(g))
    compareEvents(gridH{1},g.MHW)
    compareEvents(gridL{1},g.MCS)
    [out{1:5}] = cellFn(a{:},'BlockSize',257);
    assert(isequaln(g.MHW,out{1}) && isequaln(gridH(2:5),out(2:5)));
    [out{1:5}] = cellFn(a{:},cold{:});
    assert(isequaln(g.MCS,out{1}) && isequaln(gridL(2:5),out(2:5)));
    clear out
    assert(isequaln(e,tableFn(a{:},'Event','both','Baseline',b)));
    seriesFn = series{i};
    assert(isequaln(A,seriesFn(a{:})));
    [empty,~,~,coldSeries] = seriesFn(a{:},cold{:});
    assert(isequaln(empty,[]) && isequaln(coldSeries,U));
    clear coldSeries
    fprintf('PASS %s, warm and cold daily intensities.\n',func2str(seriesFn));
    fprintf('PASS %s and %s, five outputs, both tails, block boundaries and reuse.\n', ...
        func2str(tableFn),func2str(cellFn));
end
end

function compareEvents(a,b)
if isequaln(a,b), return, end
[same,delta]=mhw_event_match(a,b);
assert(same && delta(1)==0,'Different events or peak intensities.');
fprintf('Maximum differences in int_mean, int_var and int_cum: %s\n',mat2str(delta(2:4),4));
end
