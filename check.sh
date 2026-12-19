#!/usr/bin/env bash
# So bản song song với bản tuần tự: kết quả có giống không, nhanh hơn bao nhiêu
# Dùng:  ./check.sh omp                     GAMESALE 0 8 0.12 d, 4 thread, chạy 3 lần
#        ./check.sh mpi                     như trên với 4 process
#        N=2 R=5 ./check.sh omp MSNBC6 0 8 0.05 a    tự chọn số worker, số lần, cấu hình
set -u
cd "$(dirname "$0")"
VER=${1:-}
case $VER in omp|mpi|hybrid) ;; *) sed -n '3,5p' "$0"; exit 1;; esac
shift
[ $# -ge 5 ] || set -- GAMESALE 0 8 0.12 d
R=${R:-3}
name=$(echo "$1" | tr 'A-Z' 'a-z')_$4
ms() { grep -o '): [0-9]* ms' | grep -o '[0-9]*'; }
line=$(./run.sh "$@" port) || { echo "$line"; exit 1; }
echo "tuần tự : $line"; t1=$(echo "$line" | ms)
ok=1
for i in $(seq 1 "$R"); do
  line=$(./run.sh "$@" "$VER") || { echo "$line"; exit 1; }
  tp=$(echo "$line" | ms)
  if python3 compare.py "results/port/raw/$name.txt" "results/$VER/raw/$name.txt" > /dev/null; then kq="giống"; else kq="KHÁC bản tuần tự"; ok=0; fi
  sp=$(awk -v a="$t1" -v b="$tp" 'BEGIN { if (b > 0) printf "%.2f", a / b; else print "?" }')
  echo "lần $i   : $line | $kq | speedup $sp"
done
[ $ok = 1 ] && echo "=> Đúng: cả $R lần đều ra cùng tập rule với bản tuần tự." || echo "=> SAI: có lần ra khác bản tuần tự."
