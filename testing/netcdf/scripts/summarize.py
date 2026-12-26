"""Summarize native timers and compare exact events on the one Tasman grid.

python summarize.py RUN_DIR RESULTS_DIR
"""
from pathlib import Path
import sys, hashlib
import pandas as pd
import numpy as np
src,dest=map(Path,sys.argv[1:3])
dest.mkdir(exist_ok=True,parents=True)
labels={
 'old':'m_mhw1.0 detect (default)', 'oldc':'m_mhw1.0 detectc (default)',
 'old_1':'m_mhw1.0 detect 1T', 'oldc_1':'m_mhw1.0 detectc 1T',
 'pure':'m_mhw-dev detect (default)', 'purec':'m_mhw-dev detectc (default)',
 'pure_1':'m_mhw-dev detect 1T', 'purec_1':'m_mhw-dev detectc 1T',
 'mex8':'m_mhw-dev detect_mex 8T', 'mex8c':'m_mhw-dev detectc_mex 8T',
 'mex1':'m_mhw-dev detect_mex 1T', 'mex1c':'m_mhw-dev detectc_mex 1T',
 'mex7':'m_mhw-dev detect_mex (percentile=python) 8T',
 'mex7_1':'m_mhw-dev detect_mex (percentile=python) 1T',
 'pure7':'m_mhw-dev detect (percentile=python, default threads)',
 'pure7_1':'m_mhw-dev detect (percentile=python) 1T',
 'mx_standard_1':'marine-extremes standard 1T','mx_standard_8':'marine-extremes standard 8T',
 'mx_m_mhw_1':'marine-extremes m_mhw 1T','mx_m_mhw_8':'marine-extremes m_mhw 8T',
 'hw3_1':'heatwave3 1T','hw3_8':'heatwave3 8T','heatwaveR':'heatwaveR',
 'oliver':'Oliver marineHeatWaves'}
runs=pd.concat([pd.read_csv(p) for p in sorted(src.glob('*_times.csv'))],ignore_index=True)
assert set(runs.method)==set(labels),set(labels).symmetric_difference(runs.method)
assert runs.groupby('method').run.apply(lambda g:sorted(g)==[1,2,3]).all()
assert runs.groupby('method').events.nunique().eq(1).all()
type5=['old','oldc','pure','purec','mex8','mex8c','old_1','oldc_1','pure_1','purec_1','mex1','mex1c']
type7=['pure7','pure7_1','mex7','mex7_1']
assert runs[runs.method.isin(type5)].equal_all_10_to_old.eq(1).all()
summary=runs.groupby('method').agg(median_s=('seconds','median'),min_s=('seconds','min'),
 max_s=('seconds','max'),runs=('seconds','size'),events=('events','first'),
 median_read_s=('read_s','median'),median_clim_s=('clim_s','median'),
 median_pandas_extra_s=('pandas_extra_s','median'))
summary['label']=[labels[m] for m in summary.index]
summary['old_s_over_method_s']=summary.loc['old','median_s']/summary.median_s
summary['method_s_over_mex8_s']=summary.median_s/summary.loc['mex8','median_s']
summary['median_detection_s']=(runs.seconds-runs.read_s).groupby(runs.method).median()
keys=['x','y','start','end']
def catalog(m):
    e=pd.read_csv(src/(m+'_events.csv'),float_precision='round_trip')
    assert len(e)==summary.loc[m,'events'] and not e.duplicated(keys).any()
    assert e.x.between(1,32).all() and e.y.between(1,32).all()
    assert e.start.min()>=19930101 and e.end.max()<=20161231 and e.duration.min()>=5
    assert not e[keys+['duration','peak']].isna().any().any()
    if not pd.api.types.is_numeric_dtype(e.category):
        e['category']=e.category.str.split().str[-1].map(
            {'Moderate':1,'Strong':2,'Severe':3,'Extreme':4})
    e=e.sort_values(keys).reset_index(drop=True)
    dates=lambda c: (pd.to_datetime(e[c].astype(str),format='%Y%m%d')-pd.Timestamp('1993-01-01')).dt.days.to_numpy()
    a,b=dates('start'),dates('end')
    assert np.array_equal(b-a+1,e.duration)
    sites=((e.x-1)*32+e.y-1).to_numpy(dtype=int)
    if m=='oliver':
        assert len(np.unique(sites))==941
    assert np.all((sites[1:]!=sites[:-1]) | (a[1:]>b[:-1]))
    # A global day ID allows an inclusive MHW-day union comparison at all 1024 sites.
    diff=np.zeros((1024,8767),dtype=np.int8)
    diff[sites,a]=1
    np.add.at(diff,(sites,b+1),-1)
    mask=np.cumsum(diff,axis=1,dtype=np.int8)[:,:-1]
    assert mask.sum()==e.duration.sum()
    summary.loc[m,'sites_with_events']=len(np.unique(sites))
    summary.loc[m,'event_grid_days']=e.duration.sum()
    summary.loc[m,'key_sha256']=hashlib.sha256(e[keys].to_numpy(dtype='<i8').tobytes()).hexdigest()
    return e.set_index(keys),np.packbits(mask)
events,masks={},{}
for method in labels:
    events[method],masks[method]=catalog(method)
for group in (type5,type7):
    for m in group[1:]:
        pd.testing.assert_frame_equal(events[m],events[group[0]],check_exact=True)
for a,b in [('mx_standard_1','mx_standard_8'),('mx_m_mhw_1','mx_m_mhw_8'),('hw3_1','hw3_8')]:
    pd.testing.assert_frame_equal(events[a],events[b],check_exact=True)
summary[['event_grid_days','sites_with_events']]=summary[['event_grid_days','sites_with_events']].astype(int)
summary = summary.sort_values('median_s', kind='stable')
summary.to_csv(dest/'summary.csv',float_format='%.10g')
# Keep trial numbers in order within each group of three runs.
runs.sort_values('run').set_index('method').loc[summary.index].to_csv(dest/'runs.csv')
print(summary[['median_s','min_s','max_s','events','event_grid_days']])
popcnt=np.unpackbits(np.arange(256,dtype='uint8')[:,None],axis=1).sum(axis=1)
def compare(m,ref):
    a,b=events[m],events[ref]
    match=a.join(b,how='inner',lsuffix='_a',rsuffix='_b')
    common=len(match)
    days=int(popcnt[masks[m]&masks[ref]].sum())
    days_union=int(a.duration.sum()+b.duration.sum()-days)
    delta=abs(match.peak_a-match.peak_b)
    return dict(method=m,reference=ref,exact_site_start_end=common,
        only_method=len(a)-common,only_reference=len(b)-common,
        reference_pct=100*common/len(b),event_jaccard_pct=100*common/(len(a)+len(b)-common),
        grid_days_intersection=days,grid_days_union=days_union,grid_days_jaccard_pct=100*days/days_union,
        peak_max_abs_delta_C=delta.max(),peak_mean_abs_delta_C=delta.mean(),
        peak_delta_gt_1e_6=int((delta>1e-6).sum()),
        categories_compared=int((match.category_a.notna()&match.category_b.notna()).sum()),
        categories_equal=int((match.category_a==match.category_b).sum()))
pairs=[(m,ref) for ref in ('old','oliver') for m in labels]
for n in ('1','8'):
    pairs.extend([('hw3_'+n,'heatwaveR'),('mex'+n,'mx_m_mhw_'+n),
                  ('mx_standard_'+n,'pure7'),('mx_m_mhw_'+n,'mx_standard_'+n)])
overlap=pd.DataFrame([compare(m,ref) for m,ref in pairs])
overlap.to_csv(dest/'event_overlap.csv',index=False,float_format='%.12g')
print(overlap[['method','reference','exact_site_start_end','only_method','only_reference','peak_max_abs_delta_C','categories_equal']].to_string(index=False))
# Export only unique catalogues, keeping their exact method mapping.
catalogs=dest/'events'
catalogs.mkdir(exist_ok=True)
unique=[]
for m in labels:
    target=next((prev for prev in unique if events[m].equals(events[prev])),None)
    if target is None:
        unique.append(m)
        target=m
        events[m].to_csv(catalogs/(m+'.csv.gz'),compression={'method':'gzip','compresslevel':5,'mtime':0})
    summary.loc[m,'file']='events/'+target+'.csv.gz'
summary[['label','file','key_sha256']].to_csv(dest/'event_files.csv')
# Exact mismatches by start month, keeping direction explicit.
monthly=[]
for m,ref in [('heatwaveR','oliver'),('oliver','heatwaveR'),('old','oliver'),
              ('pure7','oliver'),('hw3_8','heatwaveR'),('mx_m_mhw_8','old')]:
    unique_keys=events[m].index.difference(events[ref].index)
    months=unique_keys.get_level_values('start')//100%100
    for month in range(1,13):
        monthly.append(dict(method=m,reference=ref,start_month=month,unmatched=int((months==month).sum())))
pd.DataFrame(monthly).to_csv(dest/'unmatched_by_month.csv',index=False)
