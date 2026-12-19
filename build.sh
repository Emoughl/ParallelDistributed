#!/usr/bin/env bash
# Build một hoặc nhiều bản từ src/ vào bin/
# Dùng:  ./build.sh port     build src/mcor_port.cpp -> bin/mcor_port
#        ./build.sh omp      (tương tự: prof, omp, mpi, hybrid)
#        ./build.sh          build mọi bản đang có trong src/
# macOS cần: brew install libomp open-mpi
cd "$(dirname "$0")"
mkdir -p bin
if [ "$(uname)" = "Darwin" ]; then
  CXX=clang++
  OMP="-Xpreprocessor -fopenmp -I$(brew --prefix libomp)/include -L$(brew --prefix libomp)/lib -lomp"
else
  CXX=g++
  OMP="-fopenmp"
fi
FLAGS="-O2 -std=c++17 -w"
build() {
  [ -f src/mcor_$1.cpp ] || { echo "--  chưa có src/mcor_$1.cpp"; return 1; }
  case $1 in
    omp)    cmd="$CXX $FLAGS -o bin/mcor_$1 src/mcor_$1.cpp $OMP" ;;
    mpi)    cmd="mpicxx $FLAGS -o bin/mcor_$1 src/mcor_$1.cpp" ;;
    hybrid) cmd="mpicxx $FLAGS -o bin/mcor_$1 src/mcor_$1.cpp $OMP" ;;
    *)      cmd="$CXX $FLAGS -o bin/mcor_$1 src/mcor_$1.cpp" ;;
  esac
  if $cmd; then echo "ok  bin/mcor_$1"; else echo "LỖI khi build src/mcor_$1.cpp"; return 1; fi
}
if [ $# -gt 0 ]; then
  for v in "$@"; do build "$v"; done
else
  for f in src/mcor_*.cpp; do v=${f#src/mcor_}; build "${v%.cpp}"; done
fi
