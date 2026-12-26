#!/bin/bash
#SBATCH --job-name=mhw_compare
#SBATCH --nodes=1
#SBATCH --ntasks=8
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=4G
#SBATCH --time=00:30:00
set -eo pipefail
module load "${MATLAB_MODULE:-MATLAB/R2024b}"
cd "$SLURM_SUBMIT_DIR"
mkdir -p "$MHW_DIR/comparison"
srun --cpu-bind=cores --kill-on-bad-exit=1 matlab -singleCompThread -batch \
    "k=str2double(getenv('SLURM_PROCID')); compare_results(getenv('MHW_DIR'),1+k:8:512)"
matlab -singleCompThread -batch "folder=getenv('MHW_DIR'); merge_results(folder); job=getenv('MHW_RUN_JOB'); if ~isempty(job), report_timings(folder,str2double(job)); end"
