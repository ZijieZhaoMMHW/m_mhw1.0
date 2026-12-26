function test_event_match
%TEST_EVENT_MATCH A change to one event must not pass as rounding.
names={'mhw_onset','mhw_end','mhw_dur','int_max','int_mean','int_var',...
    'int_cum','xloc','yloc','category'};
x=[19930101 19930105 5 1.4 1 .2 5 1 2 1];
a=array2table(x,'VariableNames',names);
b=a;
b.int_mean=b.int_mean+eps;
assert(~isequaln(a,b) && mhw_event_match(a,b))
assert(mhw_event_match({[],x},{[],b{:,:}}))
assert(~mhw_event_match({[],x},{x,[]}))
assert(~mhw_event_match({x,[]},{x;[]}))
assert(mhw_event_match(a([],:),a([],:)))
for i=1:10
    b=a;
    b{1,i}=b{1,i}+1e-6;
    assert(~mhw_event_match(a,b))
    b{1,i}=NaN;
    assert(~mhw_event_match(a,b) && mhw_event_match(b,b))
end
disp('PASS event fields, missing values and cell layout.')
end
