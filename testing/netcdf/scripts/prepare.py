"""Usage: python prepare.py TOOLBOX/data RUN_DIR"""
import sys, pathlib, hashlib
import numpy as np, h5py
from netCDF4 import Dataset
from datetime import date
src,run=map(pathlib.Path,sys.argv[1:3])
run.mkdir(exist_ok=True,parents=True)
with h5py.File(src/'lon_and_lat.mat') as f:
    x=f['lon_used'][:].ravel()
    y=f['lat_used'][:].ravel()
parts=[]
for yr in range(1982,2017):
    name=f'sst_{yr}'
    with h5py.File(src/(name+'.mat')) as f:
        parts.append(f[name][:])
sst=np.concatenate(parts).astype('<f8')
assert sst.shape==(12784,32,32)
good=np.isfinite(sst)
wet=good.any(axis=0)
assert wet.sum()==941
print('dates, lat, lon',sst.shape,'wet cells',wet.sum(),'partial series',np.sum(wet & ~good.all(axis=0)))
print('sha256 t,y,x little endian float64',hashlib.sha256(sst.tobytes()).hexdigest())
with Dataset(run/'tasman.nc','w',format='NETCDF3_64BIT_OFFSET') as n:
    for nm,v,unit,ax,standard in [('lon',x,'degrees_east','X','longitude'),('lat',y,'degrees_north','Y','latitude'),('time',np.arange(len(sst)),'days since 1982-01-01 00:00:00','T','time')]:
        n.createDimension(nm,len(v))
        a=n.createVariable(nm,'f8',(nm,))
        a.units=unit;a.axis=ax;a.standard_name=standard
        if nm=='time':a.calendar='standard'
        a[:]=v
    a=n.createVariable('sst','f8',('time','lat','lon'),fill_value=-9999.)
    a.units='degree_Celsius';a.standard_name='sea_surface_temperature'
    a[:]=np.where(good,sst,-9999.)
with Dataset(run/'tasman.nc') as n:
    assert np.array_equal(n['sst'][:].filled(np.nan),sst,equal_nan=True)
