function result = mhw_warming(warming,threshold,width,mu,sigma)
%MHW_WARMING Mean peak intensity and duration of isolated warm pulses.
%   T = mhw_warming(0:0.05:0.7) uses a fixed threshold of 1.3 deg C,
%   a pulse width of 20 days and normally distributed amplitudes with
%   mean 0.3 deg C and standard deviation 0.3 deg C.
%
%   T = mhw_warming(warming,threshold,width,mu,sigma) changes these
%   parameters. Warming is a vector of nonnegative background anomalies
%   (deg C), each below threshold. The reference is always zero warming.
%
%   For each warming level, Probability is the fraction of pulses detected
%   as MHWs. Peak (deg C) and Duration (days) are means over those events.
%   OriginalPeak and OriginalDuration follow only the pulses detected at
%   zero warming, allowing their start and end dates to change.
%
%   This is an idealised experiment, not a detector for observed SST.
%   Each pulse is symmetric about day zero and cannot merge with others.
%   See also DETECT, DETECTC.

if nargin<2, threshold = 1.3; end
if nargin<3, width = 20; end
if nargin<4, mu = 0.3; end
if nargin<5, sigma = 0.3; end
validateattributes(threshold,{'numeric'},{'scalar','real','finite','positive'})
validateattributes(width,{'numeric'},{'scalar','real','finite','positive'})
validateattributes(mu,{'numeric'},{'scalar','real','finite'})
validateattributes(sigma,{'numeric'},{'scalar','real','finite','positive'})
validateattributes(warming,{'numeric'},{'vector','real','finite','nonempty','nonnegative','<',threshold})
m = double(warming(:));
gap = double(threshold)-m;
width = double(width);
mu = double(mu);
sigma = double(sigma);

% Day j exceeds the threshold if A > (threshold-m)*exp(j^2/(2*width^2)).
% Five consecutive days require both days -2 and +2 to exceed it.
tail = @(z) 0.5*erfc(z/sqrt(2));
cutoff = @(g,j) (g.*exp(0.5*(j/width)^2)-mu)/sigma;
z0 = cutoff(double(threshold),2);
z = cutoff(gap,2);
p0 = tail(z0);
if p0 < realmin
    error('mhw_warming:RareEvent','The reference event probability is too small to resolve.')
end
p = tail(z);

% Conditional mean amplitude of a normal variable above the cutoff.
density = @(x) exp(-0.5*x.^2)/sqrt(2*pi);
peak = m+mu+sigma*density(z)./p;
original_peak = m+mu+sigma*density(z0)/p0;

% Each additional pair of days contributes twice its conditional probability.
% For original events both the initial and the day-j cutoffs must be met.
duration = 5*ones(size(m));
original_duration = duration;
for j = 3:10000
    pj = tail(cutoff(gap,j));
    if all(pj==0), break; end
    duration = duration+2*pj./p;
    original_duration = original_duration+2*min(pj,p0)/p0;
end
if any(pj>0)
    error('mhw_warming:LongPulse','The duration sum extends beyond 10000 days on each side.')
end
result = table(m,p,peak,duration,original_peak,original_duration, ...
    'VariableNames',{'Warming','Probability','Peak','Duration','OriginalPeak','OriginalDuration'});
end
