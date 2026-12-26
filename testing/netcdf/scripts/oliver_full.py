"""Pass the same dates as an ndarray or as read. Do not change the Oliver module.
Usage: python oliver_full.py tasman.nc output_dir previous_events.csv [as_read|ndarray]
"""
from pathlib import Path
import csv,sys,time,warnings
from datetime import date
import numpy as np
import marineHeatWaves as mhw
from netCDF4 import Dataset
warnings.filterwarnings("ignore",category=DeprecationWarning,module="marineHeatWaves")
src,dest,previous=map(Path,sys.argv[1:4])
mode=sys.argv[4] if len(sys.argv)>4 else 'ndarray'
assert mode in ('as_read','ndarray')
dest.mkdir(exist_ok=True,parents=True)
def read():
    with Dataset(src) as f:
        s=f['sst'][:].filled(np.nan)
        t=f['time'][:].astype('int64')+date(1982,1,1).toordinal()
        if mode=='ndarray':
            assert not np.ma.getmaskarray(t).any()
            t=np.asarray(t,dtype=np.int64)
    iy,ix=np.where(np.isfinite(s).any(axis=0))
    assert len(iy)==941 and s.shape==(12784,32,32)
    return np.ascontiguousarray(s[:,iy,ix].T),t,ix,iy
def one(row,t):
    return mhw.detect(t[-8766:],row[-8766:].copy(),climatologyPeriod=[1982,2005],
        alternateClimatology=[t[:8771],row[:8771]],pctile=90,windowHalfWidth=5,
        smoothPercentile=True,smoothPercentileWidth=31,minDuration=5,
        joinAcrossGaps=True,maxGap=2,maxPadLength=False,coldSpells=False)[0]
def warm():
    v,t,_,_=read()
    for j in (0,120,700):one(v[j],t)
warm()
start=time.perf_counter()
v,t,ix,iy=read()
loaded=time.perf_counter()
events=[]
for i,row in enumerate(v):
    events.append(one(row,t))
    if (i+1)%200==0:print(mode,i+1,round(time.perf_counter()-start,2),flush=True)
stop=time.perf_counter()
n=sum(e['n_events'] for e in events)
print(mode,stop-start,loaded-start,n)
bad=0
with previous.open(newline='') as f:
    r=csv.reader(f)
    next(r)
    for j,e in enumerate(events):
        for k in range(e['n_events']):
            values=next(r)
            expect=[ix[j]+1,iy[j]+1,e['date_start'][k].strftime('%Y%m%d'),
                    e['date_end'][k].strftime('%Y%m%d'),e['duration'][k],
                    e['intensity_max'][k],e['category'][k]]
            assert values==list(map(str,expect))
            if not np.isfinite(e['rate_decline'][k]):
                bad+=1
                assert e['time_end'][k]==t[-1] and e['time_peak'][k]==t[-1]
    assert next(r,None) is None
print('All exported records identical. Nonfinite rate_decline count',bad)
with (dest/('oliver_'+mode+'.csv')).open('w',newline='') as f:
    w=csv.writer(f)
    w.writerow(['mode','total_s','input_and_setup_s','events','equal_exported_records','nonfinite_rate_decline'])
    w.writerow([mode,stop-start,loaded-start,n,n,bad])
