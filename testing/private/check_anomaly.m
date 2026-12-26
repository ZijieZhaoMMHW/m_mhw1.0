function check_anomaly(x,y,label)
%CHECK_ANOMALY Check climatology or anomalies from different summation orders.
if isequaln(x,y), return, end
assert(isequal(size(x),size(y)) && strcmp(class(x),class(y)), ...
    'Different dimensions or types for %s.',label);
assert(isequal(isnan(x),isnan(y)),'Different missing values for %s.',label);
d=abs(x(~isnan(x))-y(~isnan(y)));
assert(all(d<=1e-12),'Different values for %s.',label);
fprintf('%s, maximum absolute difference %.3g\n',label,max(d));
end
