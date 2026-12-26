"""Run from an isolated Python with Oliver's unmodified module on PYTHONPATH."""
import os, sys, csv, time, warnings
from pathlib import Path
from datetime import date
import numpy as np
from netCDF4 import Dataset
import marineHeatWaves as mhw
warnings.filterwarnings("ignore",category=DeprecationWarning,module="marineHeatWaves")
src, dest = map(Path,sys.argv[1:3])
runs=int(sys.argv[3]) if len(sys.argv)>3 else 3
dest.mkdir(exist_ok=True,parents=True)
base=date(1982,1,1).toordinal()
def load():
    with Dataset(src) as f:
        s=f['sst'][:].filled(np.nan)
        t=f['time'][:].astype('int64')+base
    assert s.shape==(12784,32,32)
    iy,ix=np.where(np.isfinite(s).any(axis=0))
    assert len(iy)==941
    return np.ascontiguousarray(s[:,iy,ix].T),t,ix,iy
def one(row,t):
    # Supply the 24-year reference and the five available right-hand shoulder days.
    # The first baseline day is also the first day present in the input.
    return mhw.detect(t[-8766:],row[-8766:].copy(),climatologyPeriod=[1982,2005],
        alternateClimatology=[t[:8771],row[:8771]],pctile=90,windowHalfWidth=5,
        smoothPercentile=True,smoothPercentileWidth=31,minDuration=5,
        joinAcrossGaps=True,maxGap=2,maxPadLength=False,coldSpells=False)[0]
def warm():
    v,t,_,_=load()
    for j in (0,120,700): one(v[j],t)
warm()
with (dest/'oliver_times.csv').open('w',newline='') as log:
    wr=csv.writer(log);wr.writerow(['method','run','seconds','events'])
    for r in range(1,runs+1):
        start=time.perf_counter()
        v,t,ix,iy=load()
        events=[]
        for j,row in enumerate(v):
            events.append(one(row,t))
            if (j+1)%200==0:print('Oliver',r,j+1,round(time.perf_counter()-start,2),flush=True)
        elapsed=time.perf_counter()-start
        count=sum(ev['n_events'] for ev in events)
        wr.writerow(['oliver',r,elapsed,count]);log.flush()
        print(r,elapsed,count,flush=True)
        import hashlib
        check=hashlib.sha256()
        for e in events:
            check.update(np.asarray([e['time_start'],e['time_end'],e['duration']],dtype='<i8').tobytes())
        if r==1:
            signature=check.digest()
            with (dest/'oliver_events.csv').open('w',newline='') as out:
                cw=csv.writer(out);cw.writerow(['x','y','start','end','duration','peak','category'])
                for j,e in enumerate(events):
                    for a,b,n,p,c in zip(e['date_start'],e['date_end'],e['duration'],e['intensity_max'],e['category']):
                        cw.writerow([ix[j]+1,iy[j]+1,a.strftime('%Y%m%d'),b.strftime('%Y%m%d'),n,p,c])
        else:assert signature==check.digest()
        del events, v
