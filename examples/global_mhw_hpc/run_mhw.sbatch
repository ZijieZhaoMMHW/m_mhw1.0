#!/bin/bash
#SBATCH --job-name=global_mhw
#SBATCH --nodes=1
#SBATCH --ntasks=64
#SBATCH --cpus-per-task=1
#SBATCH --mem=240G
#SBATCH --time=00:45:00
set -eo pipefail
cd "$SLURM_SUBMIT_DIR"
module load "${MATLAB_MODULE:-MATLAB/R2024b}"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
: "${MHW_DIR:?Set MHW_DIR first}"
test -s "$MHW_DIR/blocks.mat"
log="$MHW_DIR/logs/time_${SLURM_JOB_ID}.csv"
echo "method,tasks,cpus_per_task,existing_blocks,elapsed_s" > "$log"
echo "$SLURM_JOB_ID $(hostname) $(date -Is)"
lscpu | grep -E '^Model name|^Socket|^Core|^Thread'

# Keep the same 64 CPUs for each of the three job steps.
for method in ${METHODS:-matlab cpu1 cpu8}; do
    case "$method" in
        matlab|cpu1) n=64; c=1 ;;
        cpu8) n=8; c=8 ;;
        *) exit 1 ;;
    esac
    mkdir -p "$MHW_DIR/$method"
    existing=$(find "$MHW_DIR/$method" -name 'MHW_*.mat.csv' | wc -l)
    export MHW_METHOD=$method
    start=$(date +%s.%N)
    srun --nodes=1 --ntasks="$n" --cpus-per-task="$c" --exact \
        --cpu-bind=cores --kill-on-bad-exit=1 bash -c '
        export MATLAB_PREFDIR=$(mktemp -d "${TMPDIR:-/tmp}/mhw.XXXXXXXX")
        exec matlab -singleCompThread -batch global_mhw'
    end=$(date +%s.%N)
    elapsed=$(awk -v start="$start" -v end="$end" 'BEGIN {printf "%.3f",end-start}')
    echo "$method,$n,$c,$existing,$elapsed" | tee -a "$log"
    test "$(find "$MHW_DIR/$method" -name 'MHW_*.mat.csv' | wc -l)" -eq 512
done
