#!/usr/bin/env bash
# Chạy thí nghiệm đo tốc độ (tuần tự + OpenMP), ghi vào results/experiments/timings.csv
# Dùng: bash run_experiments.sh
#   REPEAT=3            số lần lặp mỗi cấu hình (mặc định 1)
#   WORKERS="1 2 4 6 8" số thread cần thử
#   WL="A C"            chỉ chạy một số workload (mặc định A B C)
set -u
cd "$(dirname "$0")"
WORKERS=${WORKERS:-"1 2 4 6 8"}
REPEAT=${REPEAT:-1}
mkdir -p results/experiments
CSV=results/experiments/timings.csv
echo "version,workload,workers,run,ms" > $CSV

# Sửa mincf (cột thứ 4) sau khi dò ngưỡng để bản tuần tự chạy ~30 phút
WL_A="MSNBC6 0 8 0.014 a"
WL_B="GAMESALE 0 8 0.057 d"
WL_C="MOVIE 0 8 0.104 d"
ms() { grep -a -E -o '(时间：|Thời gian: )[0-9]+' | grep -o '[0-9]*$'; }

for wl in ${WL:-A B C}; do
  eval "set -- \$WL_$wl"
  ds=$1; a=$2; b=$3; c=$4; p=$5
  for r in $(seq 1 $REPEAT); do
    t=$(echo "$a $b $c $p" | ./bin/mcor_port DataSets/$ds.txt | ms); echo "sequential,$wl,1,$r,$t" >> $CSV
    echo "$(date +%H:%M) [$wl] tuần tự lần $r: $t ms"
    for w in $WORKERS; do
      t=$(echo "$a $b $c $p" | OMP_NUM_THREADS=$w ./bin/mcor_omp DataSets/$ds.txt | ms); echo "openmp,$wl,$w,$r,$t" >> $CSV
      echo "$(date +%H:%M) [$wl] OpenMP $w thread lần $r: $t ms"
    done
  done
done
echo "Xong. Vẽ biểu đồ: python3 plot_results.py"
