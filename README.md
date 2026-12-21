# ParallelDistributed

Song song hoá thuật toán MCoR-Miner (khai thác luật tuần tự đồng xuất hiện tối đại, không chồng lấp) bằng OpenMP, rồi đo speedup và efficiency so với bản tuần tự trên 3 dataset.

Bài báo gốc: *Maximal Co-occurrence Nonoverlapping Sequential Rule Mining*, IEEE TKDE 2023, [DOI 10.1109/TKDE.2023.3241213](https://doi.org/10.1109/TKDE.2023.3241213).

| File | Vai trò |
|---|---|
| `src/mcor_port.cpp` | Bản tuần tự |
| `src/mcor_omp.cpp` | Bản OpenMP |
| `build.sh` | Biên dịch `src/` vào `bin/` |
| `run_experiments.sh` | Chạy toàn bộ thí nghiệm, ghi `results/experiments/timings.csv` |
| `plot_results.py` | Đọc `timings.csv`, vẽ biểu đồ và tạo bảng |

Cách chạy trực tiếp từng chương trình và cách đọc output: xem [src/README.md](src/README.md).

Mọi lệnh dưới đây chạy từ thư mục gốc của project.

## 1. Cài đặt

macOS:

```bash
xcode-select --install
brew install libomp
```

Linux chỉ cần `g++` (đã có sẵn OpenMP).

Thư viện Python để vẽ biểu đồ:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install pandas matplotlib
```

## 2. Chuẩn bị dataset

Dataset không nằm trong repo này. Script cần 3 file:

```
DataSets/MSNBC6.txt
DataSets/GAMESALE.txt
DataSets/MOVIE.txt
```

Nếu vừa clone project và chưa có `DataSets`, tải từ repo của tác giả bài báo:

```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/wuc567/Pattern-Mining.git ../Pattern-Mining
git -C ../Pattern-Mining sparse-checkout set MCoR-Miner/DataSets
ln -s ../Pattern-Mining/MCoR-Miner/DataSets DataSets
```

Kiểm tra trước khi chạy:

```bash
ls -lL DataSets/MSNBC6.txt DataSets/GAMESALE.txt DataSets/MOVIE.txt
```

Bước kiểm tra này quan trọng: nếu thiếu file, chương trình không báo lỗi mà ghi thời gian `0 ms` vào `timings.csv`.

## 3. Build

```bash
./build.sh              # build tất cả
./build.sh port         # chỉ bản tuần tự
./build.sh omp          # chỉ bản OpenMP
```

Thành công thì in `ok  bin/mcor_port` và `ok  bin/mcor_omp`. Sửa code trong `src/` xong phải build lại.

## 4. Chạy thử nhanh

Nên chạy thử trước khi chạy cả bộ thí nghiệm. Hai lệnh sau mất khoảng vài chục giây và không ghi gì vào `results/`:

```bash
echo "0 8 0.12 d" | ./bin/mcor_port DataSets/GAMESALE.txt | grep -a "gian:"
echo "0 8 0.12 d" | OMP_NUM_THREADS=2 ./bin/mcor_omp DataSets/GAMESALE.txt | grep -a "gian:"
```

Bản OpenMP phải nhanh hơn, và cả hai phải khác `0 ms`.

## 5. Chạy toàn bộ thí nghiệm

```bash
bash run_experiments.sh          # chạy trong terminal
bash run_experiments.sh bg       # chạy ngầm, đóng terminal vẫn chạy
tail -f results/experiments/log.txt   # xem tiến độ khi chạy ngầm
bash run_experiments.sh stop     # dừng bản chạy ngầm
```

Tổng cộng 48 lần chạy, mất khoảng 8 đến 9 giờ trên Apple M2. Trên macOS, chế độ `bg` tự giữ máy không ngủ; nếu chạy trong terminal thì dùng `caffeinate -ims bash run_experiments.sh`. Nên cắm sạc và tắt ứng dụng nặng để số đo ổn định.

Thí nghiệm gồm 2 phần:

| Phần | mincf | Cấu hình đo |
|---|---|---|
| Theo số luồng | Ngưỡng gốc | Tuần tự, OpenMP 2, 4, 6, 8, 10 luồng |
| Theo ngưỡng | 5 ngưỡng còn lại | Tuần tự, OpenMP 2 luồng |

| Dataset | mingap | maxgap | prefix | Ngưỡng gốc | 5 ngưỡng còn lại |
|---|---|---|---|---|---|
| MSNBC6 | 0 | 8 | a | 0.014 | 0.016, 0.018, 0.020, 0.022, 0.024 |
| GAMESALE | 0 | 8 | d | 0.057 | 0.059, 0.061, 0.063, 0.065, 0.067 |
| MOVIE | 0 | 8 | d | 0.104 | 0.106, 0.108, 0.110, 0.112, 0.114 |

### Chạy tiếp và chạy lại

Bị dừng giữa chừng thì chạy lại đúng lệnh cũ: cấu hình đã có trong `timings.csv` được bỏ qua, cấu hình đang dở chạy lại từ đầu.

Muốn đo lại một vài cấu hình, xoá các dòng tương ứng trong `timings.csv` rồi chạy lại script.

Muốn đo lại tất cả, sao lưu trước vì `FRESH=1` xoá `timings.csv` cũ:

```bash
cp results/experiments/timings.csv results/experiments/timings_backup.csv
FRESH=1 bash run_experiments.sh bg
```

### Đổi cấu hình

Dùng biến môi trường `CONFIGS` (mỗi dòng: `dataset mingap maxgap prefix` rồi các ngưỡng, ngưỡng gốc đứng đầu và phải nhỏ nhất) và `SWEEP` (danh sách số luồng):

```bash
CONFIGS="GAMESALE 0 8 d 0.12 0.14" SWEEP="2 4" bash run_experiments.sh
```

Kết quả vẫn ghi chung vào `timings.csv`, nên sao lưu file này trước để không lẫn với số liệu báo cáo. Với cấu hình tự đặt, thời gian còn lại trên thanh tiến độ có thể sai nhiều.

## 6. Vẽ biểu đồ và tạo bảng

```bash
source .venv/bin/activate
python3 plot_results.py
```

Kết quả nằm trong `results/experiments/` và ghi đè bản cũ:

| File | Nội dung |
|---|---|
| `runtime_<dataset>.png` | Runtime theo mincf: tuần tự và OpenMP 2 luồng |
| `threads_<dataset>.png` | Runtime theo số luồng ở ngưỡng gốc, kèm đường lý tưởng |
| `results_table.md` | Bảng thời gian, speedup, efficiency |

Trong đó speedup S = T tuần tự / T p luồng, efficiency E = S / p. Có thể vẽ khi thí nghiệm mới xong một phần.

`timings.csv` có các cột `version,dataset,mincf,threads,ms`, với `version` là `sequential` hoặc `openmp`.

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| `brew: command not found` | Cài [Homebrew](https://brew.sh), rồi `brew install libomp` |
| Không tìm thấy `omp.h` hoặc `-lomp` | `brew install libomp`, rồi build lại |
| `Chưa có bin/mcor_port` | Chạy `./build.sh` |
| `Permission denied` khi gọi `./build.sh` | Dùng `bash build.sh` |
| Thời gian là `0 ms`, hoặc `plot_results.py` báo `ZeroDivisionError` | Thiếu dataset (mục 2). Bổ sung file, xoá các dòng có `ms` bằng 0 trong `timings.csv`, chạy lại |
| Log ghi `LỖI (exit ...)` | Xem file `results/experiments/fail_<dataset>_<mincf>_<threads>.txt` |
| `Đang chạy rồi` khi gọi `bg` | Đã có bản chạy ngầm; xem log hoặc gọi `stop` |
| `No module named 'pandas'` | `source .venv/bin/activate`, rồi `pip install pandas matplotlib` |

## Máy đo kết quả

Apple M2 (4 P-core, 4 E-core), RAM 16 GB.
