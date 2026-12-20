#!/usr/bin/env bash
# Kiểm tra tính đúng: bản OpenMP phải cho cùng tập rule với bản tuần tự.
# Dùng: bash verify.sh
set -u
cd "$(dirname "$0")"
mkdir -p results/verify
fail=0
for c in "GAMESALE 0 8 0.3 d" "GAMESALE 0 8 0.12 d" "BABYSALE 0 8 0.2 a" "MSNBC 0 8 0.05 e" "TRANSACTION 0 3 0.05 z"; do
  set -- $c
  echo "$2 $3 $4 $5" | ./bin/mcor_port DataSets/$1.txt > results/verify/ref.txt
  r="$1 (mincf $4):"
  for rep in 1 2 3; do
    echo "$2 $3 $4 $5" | OMP_NUM_THREADS=4 ./bin/mcor_omp DataSets/$1.txt > results/verify/omp.txt
    python3 compare.py results/verify/ref.txt results/verify/omp.txt > /dev/null || { fail=1; r="$r omp=SAI"; }
  done
  echo "$r ${fail/0/ok}"
done
[ $fail = 0 ] && echo "=> Tất cả khớp với bản tuần tự." || echo "=> Có cấu hình sai."
