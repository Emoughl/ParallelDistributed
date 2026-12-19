#!/usr/bin/env bash
# Chạy thí nghiệm đo tốc độ, ghi vào results/experiments/timings.csv
# Dùng: bash run_experiments.sh
#   REPEAT=3          số lần lặp mỗi cấu hình
#   WORKERS="1 2 4 8" số thread / process cần thử (mặc định: 1, 2, 4, ... tới số core)
set -u
cd "$(dirname "$0")"
NCPU=$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu)
if [ -z "${WORKERS:-}" ]; then WORKERS="1"; w=2; while [ $w -le "$NCPU" ]; do WORKERS="$WORKERS $w"; w=$((w*2)); done; fi
REPEAT=${REPEAT:-3}
MPIRUN="mpirun --oversubscribe"; [ "$(id -u)" = 0 ] && MPIRUN="$MPIRUN --allow-run-as-root"
mkdir -p results/experiments
CSV=results/experiments/timings.csv
echo "version,workload,workers,run,ms" > $CSV

# Workload A: nhiều sequence (MSNBC6).  Workload B: ít sequence, cây tìm kiếm lớn (GAMESALE, mincf thấp).
WL_A="MSNBC6 0 8 0.05 a"
WL_B="GAMESALE 0 8 0.12 d"
ms() { grep -a -E -o '(时间：|Thời gian: )[0-9]+' | grep -o '[0-9]*$'; }

for wl in A B; do
  eval "set -- \$WL_$wl"
  ds=$1; a=$2; b=$3; c=$4; p=$5
  for r in $(seq 1 $REPEAT); do
    t=$(echo "$a $b $c $p" | ./bin/mcor_port DataSets/$ds.txt | ms); echo "sequential,$wl,1,$r,$t" >> $CSV
    echo "[$wl] tuần tự lần $r: $t ms"
    for w in $WORKERS; do
      t=$(echo "$a $b $c $p" | OMP_NUM_THREADS=$w ./bin/mcor_omp DataSets/$ds.txt | ms); echo "openmp,$wl,$w,$r,$t" >> $CSV
      t2=$($MPIRUN -np $w ./bin/mcor_mpi DataSets/$ds.txt $a $b $c $p 2>/dev/null | ms); echo "mpi,$wl,$w,$r,$t2" >> $CSV
      echo "[$wl] $w worker lần $r: OpenMP $t ms, MPI $t2 ms"
    done
  done
done
echo "Xong. Vẽ biểu đồ: python3 plot_results.py"
