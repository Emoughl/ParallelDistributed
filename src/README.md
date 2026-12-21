# Chạy trực tiếp mcor_port và mcor_omp

Hai chương trình nhận cùng input và cho cùng tập luật; chỉ khác cách tính support:

| File | Chương trình | Cách tính support |
|---|---|---|
| `mcor_port.cpp` | `bin/mcor_port` | Duyệt lần lượt từng sequence |
| `mcor_omp.cpp` | `bin/mcor_omp` | Chia các sequence cho nhiều luồng bằng `parallel for`, `schedule(dynamic)`, gộp kết quả bằng `reduction` |

Lệnh dưới đây chạy từ thư mục gốc của project, sau khi đã build bằng `./build.sh` và có thư mục `DataSets` (xem [README chính](../README.md)).

## Cú pháp

Đường dẫn dataset là tham số dòng lệnh, 4 tham số còn lại đọc từ stdin:

```bash
echo "<mingap> <maxgap> <mincf> <prefix>" | ./bin/mcor_port <dataset>
echo "<mingap> <maxgap> <mincf> <prefix>" | OMP_NUM_THREADS=<số luồng> ./bin/mcor_omp <dataset>
```

| Tham số | Ý nghĩa |
|---|---|
| `mingap`, `maxgap` | Số ký tự ít nhất và nhiều nhất được xen giữa hai ký tự liên tiếp của pattern |
| `mincf` | Ngưỡng confidence, dạng thập phân: `0.05` là 5%. Càng nhỏ thì càng nhiều luật và chạy càng lâu |
| `prefix` | Phần đầu cố định của mọi luật, ví dụ `a` |
| `OMP_NUM_THREADS` | Số luồng của bản OpenMP. Bỏ trống thì OpenMP tự chọn, thường bằng số core |

Chương trình không kiểm tra đường dẫn dataset: nếu thiếu hoặc sai, nó không báo lỗi rõ ràng mà thường chỉ in `0 ms`.

Dataset là file text, mỗi dòng một sequence, mỗi ký tự là một item:

```
aabbcdebb
ggfhaffbaafeeaegdefadee
```

## Ví dụ

```bash
echo "0 8 0.05 a" | ./bin/mcor_port DataSets/MSNBC6.txt > /tmp/seq.txt
echo "0 8 0.05 a" | OMP_NUM_THREADS=2 ./bin/mcor_omp DataSets/MSNBC6.txt > /tmp/omp.txt
```

Các mức chạy nhanh để thử (dưới 1 phút mỗi lần), với `mingap = 0`, `maxgap = 8`:

| Dataset | mincf | prefix |
|---|---|---|
| MSNBC6 | 0.05 | a |
| GAMESALE | 0.12 | d |
| MOVIE | 0.2 | d |

## Đọc output

| Dòng | Ý nghĩa |
|---|---|
| `candidate=` | Số luật đồng xuất hiện tìm được |
| `Filter`, `noFilter` | Số lượt bỏ qua và số lượt có tính support trên một sequence |
| `support` | Support của prefix |
| `Số item phổ biến (frequent)` | Số item đạt ngưỡng support tối thiểu, bằng support của prefix nhân mincf |
| `Số pattern loại bỏ bởi BET` | Số candidate bị cắt bởi binomial enumeration tree |
| `Thời gian: N ms` | Thời gian khai thác, không gồm đọc file và in kết quả. Đây là số ghi vào `timings.csv` |
| `Tất cả rule đồng xuất hiện (CoR)` | Từng pattern và support. Confidence của luật bằng support này chia cho support của prefix |
| `Rule tối đại (MCoR)` | Các pattern không mở rộng thêm được. Số `1` phía sau chỉ là giá trị giữ chỗ, không phải support |

Ví dụ với `prefix = a`, dòng `aba:  68334` và `support:1139046` nghĩa là luật a → ba có confidence 68334 / 1139046 ≈ 6,0%.

## Kiểm tra hai bản cho cùng kết quả

Chạy hai lệnh ở phần Ví dụ, rồi so sánh sau khi bỏ phần thời gian:

```bash
diff <(LC_ALL=C sed 's/gian: .*//' /tmp/seq.txt) <(LC_ALL=C sed 's/gian: .*//' /tmp/omp.txt) && echo "Giống nhau"
```

## Build thủ công

`build.sh` tương đương với các lệnh sau.

macOS:

```bash
mkdir -p bin
clang++ -O2 -std=c++17 -w -o bin/mcor_port src/mcor_port.cpp
clang++ -O2 -std=c++17 -w -o bin/mcor_omp src/mcor_omp.cpp -Xpreprocessor -fopenmp \
  -I"$(brew --prefix libomp)/include" -L"$(brew --prefix libomp)/lib" -lomp
```

Linux:

```bash
mkdir -p bin
g++ -O2 -std=c++17 -w -o bin/mcor_port src/mcor_port.cpp
g++ -O2 -std=c++17 -w -o bin/mcor_omp src/mcor_omp.cpp -fopenmp
```
