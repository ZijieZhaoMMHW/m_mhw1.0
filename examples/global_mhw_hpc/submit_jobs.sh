#!/bin/bash
# Run this script from examples/global_mhw_hpc on the login node.
set -euo pipefail
: "${OISST_DIR:?Set OISST_DIR to the daily SST directory}"
: "${MHW_DIR:?Set MHW_DIR to a new working directory on shared storage}"
unset METHODS
test -f "$OISST_DIR/sst_subset_19820101.nc"
mkdir -p "$MHW_DIR/logs"
submit() {
    sbatch --parsable --kill-on-invalid-dep=yes --output="$MHW_DIR/logs/%x_%j.log" "$@"
}
prep=$(submit prepare.sbatch)
echo "Preparing OISST in job $prep"
check=$(submit --dependency="afterok:$prep" check.sbatch)
echo "Checking the SST and both detectors in job $check"
run=$(submit --dependency="afterok:$check" run_mhw.sbatch)
echo "Detecting MHWs in job $run"
export MHW_RUN_JOB=$run
compare=$(submit --dependency="afterok:$run" compare.sbatch)
echo "Comparing results in job $compare"
