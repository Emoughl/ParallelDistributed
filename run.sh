#!/usr/bin/env bash
# Chạy một bản trên một dataset. Kết quả trong results/:
#   <bản>/<dataset>.txt       bảng dễ đọc (tóm tắt + danh sách rule)
#   <bản>/<dataset>.csv       cùng danh sách rule, mở bằng Rainbow CSV / Excel
#   <bản>/raw/<dataset>.txt   output gốc của chương trình (check.sh dùng file này)
# Dùng:  ./run.sh DATASET MINGAP MAXGAP MINCF PREFIX [port|prof|omp|mpi|hybrid]
#   ./run.sh GAMESALE 0 8 0.3 d          bản tuần tự (mặc định)
#   ./run.sh GAMESALE 0 8 0.12 d omp     bản OpenMP, số thread = N (mặc định 4)
#   N=2 ./run.sh MSNBC6 0 8 0.05 a mpi   bản MPI với 2 process
set -u
cd "$(dirname "$0")"
if [ $# -lt 5 ]; then sed -n '6,9p' "$0"; exit 1; fi
DS=$1; ARGS="$2 $3 $4 $5"; VER=${6:-port}; N=${N:-4}
BIN=./bin/mcor_$VER
[ -x "$BIN" ] || { echo "Chưa có $BIN, chạy: ./build.sh $VER"; exit 1; }
MPIRUN="mpirun --oversubscribe"; [ "$(id -u)" = 0 ] && MPIRUN="$MPIRUN --allow-run-as-root"
NAME=$(echo "$DS" | tr 'A-Z' 'a-z')_$4
OUT=results/$VER/$NAME; RAW=results/$VER/raw/$NAME.txt
mkdir -p results/$VER/raw
case $VER in
  mpi|hybrid) OMP_NUM_THREADS=${T:-1} $MPIRUN -np "$N" "$BIN" "DataSets/$DS.txt" $ARGS 2>/dev/null ;;
  omp)        echo "$ARGS" | OMP_NUM_THREADS=$N "$BIN" "DataSets/$DS.txt" ;;
  *)          echo "$ARGS" | "$BIN" "DataSets/$DS.txt" ;;
esac | tee "$RAW" | awk '
  BEGIN { print "type,pattern,support" }
  /\(MCoR\):|最大共生频繁模式/ { s = "MCoR"; getline; next }
  /\(CoR\):|全部共生频繁模式/  { s = "CoR";  getline; next }
  s && /^[^ :]+: +[0-9]+ *$/ { sub(/: +/, ","); print s "," $0 }' > "$OUT.csv"
T_MS=$(grep -a -E -o '(Thời gian: |时间：)[0-9]+' "$RAW" | grep -o '[0-9]*$')
C=$(grep -c '^CoR,' "$OUT.csv"); M=$(grep -c '^MCoR,' "$OUT.csv")
W=""; case $VER in omp) W=", $N thread";; mpi) W=", $N process";; hybrid) W=", $N process x ${T:-1} thread";; esac
{
  echo "Dataset : $DS"
  echo "Tham số : mingap=$2 maxgap=$3 mincf=$4 prefix=$5"
  echo "Bản     : $VER$W"
  echo "Kết quả : $T_MS ms, $C CoR, $M MCoR"
  grep -a "support_SDB" "$RAW"
  echo
  awk -F, 'NR == FNR { if (FNR > 1 && length($2) > w) w = length($2); next }
           FNR == 1 { if (w < 7) w = 7; printf "%-5s  %-" w "s  %8s\n", "Type", "Pattern", "Support";
                      d = ""; for (i = 0; i < w; i++) d = d "-"; printf "%-5s  %s  %8s\n", "-----", d, "--------"; next }
           { printf "%-5s  %-" w "s  %8s\n", $1, $2, $3 }' "$OUT.csv" "$OUT.csv"
} > "$OUT.txt"
echo "$DS ($ARGS, $VER$W): $T_MS ms, $C CoR, $M MCoR -> $OUT.txt, $OUT.csv"
grep -a "support_SDB" "$RAW"
exit 0
