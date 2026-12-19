#!/usr/bin/env bash
# Thí nghiệm data race: bỏ reduction khỏi bản OpenMP, chạy R lần (mặc định 5) với 4 thread trên GAMESALE 0 8 0.12 d
# Kết quả: results/race/runs.txt (mỗi lần một dòng) và results/race/race.diff (dòng code đã bỏ)
# Dùng: ./race_test.sh
set -u
cd "$(dirname "$0")"
R=${R:-5}
if [ "$(uname)" = "Darwin" ]; then
  CXX=clang++; OMP="-Xpreprocessor -fopenmp -I$(brew --prefix libomp)/include -L$(brew --prefix libomp)/lib -lomp"
else
  CXX=g++; OMP="-fopenmp"
fi
mkdir -p results/race
sed 's/ reduction(+:sup, sk, nsk)//' src/mcor_omp.cpp > src/mcor_race.cpp
diff src/mcor_omp.cpp src/mcor_race.cpp > results/race/race.diff
$CXX -O2 -std=c++17 -w -o bin/mcor_race src/mcor_race.cpp $OMP || { rm -f src/mcor_race.cpp; echo "LỖI build"; exit 1; }
: > results/race/runs.txt
echo "== Bản lỗi (không có reduction), $R lần, 4 thread:"
for i in $(seq 1 "$R"); do OMP_NUM_THREADS=4 ./run.sh GAMESALE 0 8 0.12 d race | head -1 | tee -a results/race/runs.txt; done
rm -f src/mcor_race.cpp bin/mcor_race
echo "== Bản đúng (có reduction):"
N=4 ./run.sh GAMESALE 0 8 0.12 d omp | head -1 | tee -a results/race/runs.txt
echo "Đã lưu results/race/runs.txt và results/race/race.diff, đã xoá file tạm."
