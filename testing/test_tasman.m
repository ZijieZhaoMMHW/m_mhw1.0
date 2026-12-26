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
tables = {@detect,@detect_mex};
cells = {@detectc,@detectc_mex};
series = {@detects,@detects_mex};
for i=1:1+double(includeMex)
    tableFn = tables{i}; cellFn = cells{i};
    [e,c,q,x,k,b] = tableFn(a{:},'Event','both','BlockSize',317);
    assert(isequaln({H,C,Q,A,K},{e.MHW,c,q(:,:,:,1),x(:,:,:,1),k(:,:,:,1)}));
    assert(isequaln({L,D,P,U,V},{e.MCS,c,q(:,:,:,2),x(:,:,:,2),k(:,:,:,2)}));
    clear c q x k
    [out{1:5}] = tableFn(a{:});
    assert(isequaln({H,C,Q,A,K},out));
    [out{1:5}] = tableFn(a{:},cold{:});
    assert(isequaln({L,D,P,U,V},out));
    assert(isequaln(H,tableFn(a{:})));
    [out{1:5}] = cellFn(a{:},'BlockSize',257);
    assert(isequaln(gridH,out));
    [out{1:5}] = cellFn(a{:},cold{:});
    assert(isequaln(gridL,out));
    clear out
    g = cellFn(a{:},'Event','both','Baseline',b);
    assert(isscalar(g) && isequaln(g.MHW,gridH{1}) && isequaln(g.MCS,gridL{1}));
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
