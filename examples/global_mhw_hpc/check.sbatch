#!/bin/bash
#SBATCH --job-name=mhw_check
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=8G
#SBATCH --time=00:15:00
set -eo pipefail
module load "${MATLAB_MODULE:-MATLAB/R2024b}"
cd "$SLURM_SUBMIT_DIR"
matlab -singleCompThread -batch "addpath('../../m_mhw'); build_mhw_mex; folder=getenv('MHW_DIR'); plan_blocks(folder); check_block(folder,getenv('OISST_DIR'))"
