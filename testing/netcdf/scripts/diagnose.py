"""Python 3.12, NumPy 1.26.4. Usage: python diagnose.py tasman.nc OUTPUT_DIR earlier_oliver_events.csv
The source file is never written. Only the diagnostic copy gets six perf_counter calls.
"""
import inspect,sys,time,hashlib,csv,warnings
from pathlib import Path
from datetime import date
import numpy as np
import marineHeatWaves as mhw
from netCDF4 import Dataset
warnings.filterwarnings("ignore",category=DeprecationWarning,module="marineHeatWaves")
src,dest,previous=map(Path,sys.argv[1:4])
dest.mkdir(exist_ok=True,parents=True)
timer=time.perf_counter
def load():
    with Dataset(src) as f:
        s=f['sst'][:].filled(np.nan)
        t=f['time'][:].astype('int64')+date(1982,1,1).toordinal()
    iy,ix=np.where(np.isfinite(s).any(axis=0))
    assert len(iy)==941 and not np.ma.getmaskarray(t).any()
    return np.ascontiguousarray(s[:,iy,ix].T),t,ix,iy
def detect(fn,v,t):
    return fn(t[-8766:],v[-8766:].copy(),climatologyPeriod=[1982,2005],
        alternateClimatology=[t[:8771],v[:8771]],pctile=90,windowHalfWidth=5,
        smoothPercentile=True,smoothPercentileWidth=31,minDuration=5,
        joinAcrossGaps=True,maxGap=2,maxPadLength=False,coldSpells=False)[0]
assert hashlib.sha256(Path(mhw.__file__).read_bytes()).hexdigest()=='3f47a51382f68894f34deaf6b466c944cf4f88f92a09a7f00f6d6acd609a0db8'
source=inspect.getsource(mhw.detect)
marks=[]
for line in ('T = len(t)','if alternateClimatology:', 'if coldSpells:', 'exceed_bool = temp -', "mhw['n_events'] = len(", 'return mhw, clim'):
    key='\n    '+line
    assert key in source
    source=source.replace(key,'\n    _ticks.append(_now())'+key,1)
ns={**vars(mhw),'_ticks':marks,'_now':timer}
exec(compile(source,'<timed-local-copy>','exec'),ns)
fn=ns['detect']
def info(e):
    return [(d.strftime('%Y%m%d'),f.strftime('%Y%m%d'),int(n),float(p),c)
            for d,f,n,p,c in zip(e['date_start'],e['date_end'],e['duration'],e['intensity_max'],e['category'])]
base={}
with previous.open(newline='') as f:
    for x,y,d,b,n,p,c in list(csv.reader(f))[1:]:
        base.setdefault((int(x),int(y)),[]).append((d,b,int(n),float(p),c))
v,t,ix,iy=load()
for j in (0,120,700): detect(fn,v[j],t);marks.clear()
del v,t
io=[]
for _ in range(3):
    start=timer()
    v,t,ix,iy=load()
    io.append(timer()-start)
print(type(t),t.dtype,'netcdf and preparation seconds',io)
with (dest/'python_input.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['time_type','masked_time_entries','read_and_setup_s'])
    w.writerows([[type(t).__name__,int(np.ma.getmaskarray(t).sum()),s] for s in io])
plain=np.asarray(t,dtype=np.int64)
assert np.array_equal(t,plain)
sites=np.rint(np.linspace(0,940,48)).astype(int)
rows=[]
for j,i in enumerate(sites):
    for kind in (['as_read','ndarray'] if j%2==0 else ['ndarray','as_read']):
        tt=t if kind=='as_read' else plain
        marks.clear()
        start=timer()
        e=detect(fn,v[i],tt)
        elapsed=timer()-start
        assert len(marks)==6
        key=(int(ix[i]+1),int(iy[i]+1))
        assert base[key]==info(e)
        rows.append([i+1,*key,kind,e['n_events'],elapsed,*np.diff(marks)])
with (dest/'python_phases.csv').open('w',newline='') as f:
    w=csv.writer(f)
    w.writerow(['i','x','y','time_type','events','wall_s','detection_calendar','reference_calendar','climatology','runs_and_gaps','statistics'])
    w.writerows(rows)
for kind in ('as_read','ndarray'):
    s=np.array([r[4:] for r in rows if r[3]==kind]).sum(axis=0)
    print(kind,'48-site totals',s,'shares',s[2:]/s[1]*100)
print('All sampled records match.')
