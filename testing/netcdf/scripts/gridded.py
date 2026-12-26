"""Usage: python gridded.py FILE.nc RUN_DIR {hw3,standard,m_mhw} THREADS [REPEATS]"""
import os, sys, csv, gc, tempfile, time
from pathlib import Path
from importlib.metadata import version
src,dest=map(Path,sys.argv[1:3])
engine=sys.argv[3]
nth=int(sys.argv[4])
runs=int(sys.argv[5]) if len(sys.argv)>5 else 3
assert engine in ('hw3','standard','m_mhw') and nth in (1,8)
os.environ['RAYON_NUM_THREADS']=str(nth)
os.environ['OPENBLAS_NUM_THREADS']='1'
os.environ['OMP_NUM_THREADS']='1'
dest.mkdir(parents=True,exist_ok=True)
import numpy as np
import pandas as pd
if engine=='hw3':
    import heatwave3 as hw
    tag='hw3_'+str(nth)
    print('heatwave3',version('heatwave3'),nth)
else:
    import marine_extremes as mx
    tag='mx_'+engine+'_'+str(nth)
    print('marine-extremes',version('marine-extremes'),nth,engine)
clim=('1982-01-01','2005-12-31')
period=('1993-01-01','2016-12-31')
def trial(folder):
    # New output prefix even during warm-up. No cached climatology or input spool.
    if engine=='hw3':
        opt=dict(file_in=str(src),name=str(folder/'run'),var_name='sst',
                 compression=0,n_threads=nth,quiet=True)
        start=time.perf_counter()
        hw.ts2clm3(**opt,climatologyPeriod=clim,roundClm=False,pctile=90,
                   windowHalfWidth=5,smoothPercentile=True,smoothPercentileWidth=31)
        mid=time.perf_counter()
        res=hw.detect_event3(**opt,time_range=period,category=True,roundRes=False,
                             minDuration=5,joinAcrossGaps=True,maxGap=2,daily='none')
        stop=time.perf_counter()
        frame=hw.hw3_export(res['events'])
        exported=time.perf_counter()
        return frame,stop-start,mid-start,exported-stop
    start=time.perf_counter()
    res=mx.detect(str(src),var='sst',event='high',baseline=clim,detect_period=period,
        pctile_high=.9,window_half_width=5,smooth_width=31,min_duration=5,max_gap=2,
        working_dtype='float64',return_clim=False,return_intensity_ts=False,
        return_daily_category_ts=False,return_event_category_ts=False,compat=engine)
    stop=time.perf_counter()
    frame=res.events.to_pandas()
    exported=time.perf_counter()
    return frame,stop-start,None,exported-stop

def normalize(f):
    def ymd(dates):
        d=pd.to_datetime(dates).dt
        return d.year*10000+d.month*100+d.day
    def key(coord,offset):
        v=(f[coord].astype(float)-offset)*4
        assert (abs(v-np.rint(v))<1e-8).all()
        return np.rint(v).astype(int)+1
    return pd.DataFrame(dict(x=key('lon',147.125),y=key('lat',-44.875),
        start=ymd(f.date_start),
        end=ymd(f.date_end),
        duration=f.duration,peak=f.intensity_max if engine=='hw3' else f.int_max,
        category=f.category if engine=='hw3' else f.category_max)
        ).sort_values(['x','y','start','end']).reset_index(drop=True)
def run():
    with (dest/(tag+'_times.csv')).open('w',newline='') as log:
        writer=csv.writer(log)
        writer.writerow(['method','run','seconds','events','clim_s','pandas_extra_s'])
        for r in range(runs+1):
            gc.collect()
            with tempfile.TemporaryDirectory(dir=dest) as temp:
                frame,secs,clim_s,export_s=trial(Path(temp))
                if r==0: print(frame.columns.tolist(),flush=True)
                result=normalize(frame)
                print(tag,r,round(secs,5),len(frame),round(export_s,5),flush=True)
                if r==0: ref=result
                else:
                    pd.testing.assert_frame_equal(result,ref,check_exact=True)
                    writer.writerow([tag,r,secs,len(frame),clim_s,export_s])
                    log.flush()
                    if r==1: result.to_csv(dest/(tag+'_events.csv'),index=False)
                del frame,result
if __name__=='__main__':run()
