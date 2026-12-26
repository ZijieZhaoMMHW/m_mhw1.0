#!/bin/bash
#SBATCH --job-name=oisst_prep
#SBATCH --nodes=1
#SBATCH --ntasks=8
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=5G
#SBATCH --time=00:45:00
set -eo pipefail
module load "${MATLAB_MODULE:-MATLAB/R2024b}"
cd "$SLURM_SUBMIT_DIR"
mkdir -p "$MHW_DIR/sst"
srun --cpu-bind=cores --kill-on-bad-exit=1 matlab -singleCompThread -batch \
  "k=str2double(getenv('SLURM_PROCID')); n=str2double(getenv('SLURM_NTASKS')); prepare_sst(getenv('OISST_DIR'),getenv('MHW_DIR'),1982+k:n:2023)"
