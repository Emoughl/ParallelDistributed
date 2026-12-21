#!/usr/bin/env bash
# Chạy toàn bộ thí nghiệm, ghi vào results/experiments/timings.csv (cột: version,dataset,mincf,threads,ms)
#   Phần 1 - tăng tốc theo số luồng: ở ngưỡng gốc (ngưỡng đầu tiên), chạy tuần tự + OpenMP 2 4 6 8 10 luồng
#   Phần 2 - thời gian theo ngưỡng: 5 ngưỡng còn lại, chạy tuần tự + OpenMP 2 luồng
# Dùng:
#   bash run_experiments.sh          chạy trực tiếp trong terminal
#   bash run_experiments.sh bg       chạy ngầm (đóng terminal vẫn chạy), xem: tail -f results/experiments/log.txt
#   bash run_experiments.sh stop     dừng bản đang chạy ngầm
# Bị dừng giữa chừng thì cứ chạy lại: cấu hình nào đã có số trong timings.csv sẽ được bỏ qua.
#   FRESH=1   xoá timings.csv cũ, chạy lại từ đầu
# Thanh tiến độ tính theo thời gian ước tính của từng lần chạy (không phải theo số lần chạy),
# lần nào chạy xong thì thay ước tính bằng thời gian thật, nên % và thời gian còn lại tự chỉnh dần.
set -u
cd "$(dirname "$0")"
OUT=results/experiments
CSV=$OUT/timings.csv
PIDF=$OUT/pid
mkdir -p $OUT

# dataset  mingap maxgap prefix  6 ngưỡng mincf (ngưỡng đầu tiên là ngưỡng gốc, tuần tự ~30 phút)
CONFIGS=${CONFIGS:-"
MSNBC6   0 8 a  0.014 0.016 0.018 0.020 0.022 0.024
GAMESALE 0 8 d  0.057 0.059 0.061 0.063 0.065 0.067
MOVIE    0 8 d  0.104 0.106 0.108 0.110 0.112 0.114
"}
SWEEP=${SWEEP:-"2 4 6 8 10"}

case "${1:-}" in
  stop)
    if [ -f $PIDF ] && kill "$(cat $PIDF)" 2>/dev/null; then echo "Đã dừng."; else echo "Không có bản nào đang chạy ngầm."; fi
    rm -f $PIDF; exit 0 ;;
  bg)
    if [ -f $PIDF ] && kill -0 "$(cat $PIDF)" 2>/dev/null; then echo "Đang chạy rồi. Xem: tail -f $OUT/log.txt"; exit 1; fi
    nohup bash "$0" run >> $OUT/log.txt 2>&1 &
    echo $! > $PIDF
    nohup caffeinate -ims -w "$(cat $PIDF)" > /dev/null 2>&1 &
    echo "Đã chạy ngầm (pid $(cat $PIDF)). Xem tiến độ: tail -f $OUT/log.txt"
    exit 0 ;;
esac

trap 'trap - TERM INT; echo; echo "$(date +%H:%M:%S) Đã dừng."; kill 0' TERM INT
for b in mcor_port mcor_omp; do [ -x bin/$b ] || { echo "Chưa có bin/$b, chạy: ./build.sh port omp"; exit 1; }; done
[ "${FRESH:-0}" = 1 ] && rm -f $CSV
[ -f $CSV ] || echo "version,dataset,mincf,threads,ms" > $CSV

# Lấy số ms từ dòng "Thời gian: N ms". So khớp phần ASCII "gian: " với LC_ALL=C để tránh lỗi ký tự có dấu trên grep của macOS.
ms() { LC_ALL=C grep -a -o 'gian: [0-9][0-9]*' | head -1 | sed 's/[^0-9]//g'; }
hms() { awk -v s="$1" 'BEGIN { s = int(s); if (s >= 3600) printf "%dh%02dm", s / 3600, s % 3600 / 60; else printf "%d:%02d", s / 60, s % 60 }'; }

# Ước tính số giây của một lần chạy (dataset, mincf, số luồng; 0 = tuần tự), lấy từ các lần đã đo khi dò ngưỡng:
# tuần tự ở ngưỡng gốc T giây, tăng mincf 0.001 thì thời gian nhân f; OpenMP chia cho speedup ước tính.
est() {
  awk -v d="$1" -v c="$2" -v t="$3" 'BEGIN {
    if (d == "MSNBC6") { T = 1633; c0 = 0.014; f = 0.76 }
    else if (d == "GAMESALE") { T = 1646; c0 = 0.057; f = 0.86 }
    else if (d == "MOVIE") { T = 1744; c0 = 0.104; f = 0.924 }
    else { T = 600; c0 = c; f = 1 }
    sp = (t <= 1) ? 1 : (t == 2) ? 1.7 : (t == 4) ? 2.8 : 3
    printf "%d", T * f ^ ((c - c0) / 0.001) / sp + 1 }'
}

# Liệt kê mọi lần chạy theo thứ tự: "dataset mingap maxgap prefix mincf threads"
plan() {
  while read -r ds a b p base rest; do
    [ -z "$ds" ] && continue
    echo "$ds $a $b $p $base 0"
    for t in $SWEEP; do echo "$ds $a $b $p $base $t"; done
  done <<< "$CONFIGS"
  while read -r ds a b p base rest; do
    [ -z "$ds" ] && continue
    for c in $rest; do echo "$ds $a $b $p $c 0"; echo "$ds $a $b $p $c 2"; done
  done <<< "$CONFIGS"
}
PLAN=$(plan)
TOTAL=$(echo "$PLAN" | wc -l | tr -d ' ')
TOTAL_EST=0
while read -r ds a b p c t; do TOTAL_EST=$((TOTAL_EST + $(est $ds $c $t))); done <<< "$PLAN"
DONE_SEC=0   # tổng thời gian thật của các lần đã xong
DONE_EST=0   # tổng thời gian ước tính của chính các lần đó

bar() {   # bar số_giây_lần_hiện_tại ước_tính_lần_hiện_tại nhãn
  awk -v ds="$DONE_SEC" -v de="$DONE_EST" -v te="$TOTAL_EST" -v el="$1" -v ec="$2" -v n="$n" -v N="$TOTAL" -v lab="$3" 'BEGIN {
    cur = (el > ec) ? el : ec
    tot = ds + cur + (te - de - ec)
    p = (ds + el) / tot; if (p > 0.999) p = 0.999
    w = 30; k = int(p * w); s = ""
    for (i = 0; i < w; i++) s = s (i < k ? "#" : "-")
    left = tot - ds - el; if (left < 0) left = 0
    printf "\r[%s] %5.1f%% | lần %d/%d | %s | còn ~%s   ", s, p * 100, n, N, lab, \
      (left >= 3600 ? sprintf("%dh%02dm", left / 3600, left % 3600 / 60) : sprintf("%dm", left / 60 + 1)) }'
}

run1() {   # run1 dataset mingap maxgap prefix mincf threads   (threads = 0 -> bản tuần tự)
  local ds=$1 a=$2 b=$3 p=$4 c=$5 t=$6 v label r e t0 el old tmp pid last rc fail
  n=$((n + 1))
  e=$(est $ds $c $t)
  if [ "$t" = 0 ]; then v=sequential; label="tuần tự"; t=1; else v=openmp; label="OpenMP $t luồng"; fi
  old=$(grep "^$v,$ds,$c,$t,[0-9]" $CSV | head -1 | cut -d, -f5)
  if [ -n "$old" ]; then
    DONE_SEC=$((DONE_SEC + old / 1000)); DONE_EST=$((DONE_EST + e))
    echo "$(date +%H:%M:%S) [$n/$TOTAL] $ds mincf=$c $label: đã có ($(hms $((old / 1000)))), bỏ qua"
    return
  fi
  tmp=$OUT/.run.tmp
  if [ $v = sequential ]; then
    (echo "$a $b $c $p" | ./bin/mcor_port DataSets/$ds.txt 2>/dev/null > $tmp) &
  else
    (echo "$a $b $c $p" | OMP_NUM_THREADS=$t ./bin/mcor_omp DataSets/$ds.txt 2>/dev/null > $tmp) &
  fi
  pid=$!
  t0=$(date +%s)
  last=-10
  while kill -0 $pid 2>/dev/null; do
    el=$(( $(date +%s) - t0 ))
    if [ $((el - last)) -ge 10 ]; then bar $el $e "$ds mincf=$c $label $(hms $el)"; last=$el; fi
    sleep 1
  done
  wait $pid
  rc=$?
  r=$(ms < $tmp)
  if [ -z "$r" ]; then   # giữ lại đầu và cuối output để xem lỗi
    fail=$OUT/fail_${ds}_${c}_${t}.txt
    { echo "exit code: $rc"; echo "size: $(wc -c < $tmp) bytes"; echo "--- đầu"; head -c 3000 $tmp; echo; echo "--- cuối"; tail -c 3000 $tmp; } > $fail
  fi
  rm -f $tmp
  el=$(( $(date +%s) - t0 ))
  DONE_SEC=$((DONE_SEC + el)); DONE_EST=$((DONE_EST + e))
  printf "\r%120s\r" ""
  if [ -n "$r" ]; then
    echo "$v,$ds,$c,$t,$r" >> $CSV
    echo "$(date +%H:%M:%S) [$n/$TOTAL] $ds mincf=$c $label: $r ms ($(hms $((r / 1000))))"
  else
    echo "$(date +%H:%M:%S) [$n/$TOTAL] $ds mincf=$c $label: LỖI (exit $rc), không đọc được thời gian, xem $fail"
  fi
}

n=0
echo "$(date +%H:%M:%S) Bắt đầu: $TOTAL lần chạy, ước tính tổng ~$(hms $TOTAL_EST)"
while read -r ds a b p c t; do run1 $ds $a $b $p $c $t; done <<< "$PLAN"
printf "[%s] 100.0%% | %d/%d lần | xong sau %s\n" "##############################" $TOTAL $TOTAL "$(hms $DONE_SEC)"
rm -f $PIDF
echo "$(date +%H:%M:%S) Xong. Vẽ biểu đồ và bảng: python3 plot_results.py"
