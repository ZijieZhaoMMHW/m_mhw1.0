#!/bin/sh
# Called by build_mhw_mex('clang') for the Intel MATLAB C Matrix API.
set -eu
root=$1
out=$2
source_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
xcrun clang -arch x86_64 -DMATLAB_MEX_FILE -DMATLAB_MEXCMD_RELEASE=R2018a \
    -I"$root/extern/include" -c "$root/extern/version/c_mexapi_version.c" -o "$out/api.o"
xcrun clang++ -arch x86_64 -std=c++14 -O3 -Wall -Wextra \
    -DMATLAB_MEX_FILE -DMATLAB_MEXCMD_RELEASE=R2018a -I"$root/extern/include" \
    -bundle "$source_dir/mhw_quantile_mex.cpp" "$out/api.o" \
    -L"$root/bin/maci64" -lmex -lmx -o "$out/mhw_quantile_mex.mexmaci64"
