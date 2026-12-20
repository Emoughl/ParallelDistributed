#!/usr/bin/env python3
# Đọc results/experiments/timings.csv (do run_experiments.sh tạo), vẽ biểu đồ và in 2 bảng cho báo cáo.
# Mỗi dataset 2 biểu đồ riêng, kiểu giống hình mẫu (trục y log, Runtime (ms), lưới chấm, legend góc dưới phải):
#   runtime_<dataset>.png   Runtime theo ngưỡng mincf: Tuần tự và OpenMP 2 luồng (mincf giảm dần từ trái sang phải)
#   threads_<dataset>.png   Runtime theo số luồng ở ngưỡng gốc: OpenMP và đường lý tưởng T_tuần tự / p
#   results_table.md        Bảng 1 (theo ngưỡng) và Bảng 2 (theo số luồng)
# Dùng: python3 plot_results.py      (cần: pip3 install pandas matplotlib)
# Speedup S = T_tuần_tự / T_p, Efficiency E = S / p. Nếu một cấu hình chạy nhiều lần thì lấy median.
# Chạy được cả khi thí nghiệm mới xong một phần.

import math

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter, LogLocator, NullFormatter
import pandas as pd

OUT = "results/experiments"
ORDER = ["MSNBC6", "GAMESALE", "MOVIE"]


def num(x, nd=2):
    """Số kiểu Việt Nam: 1.633.560 và 1,85"""
    return f"{x:,.0f}".replace(",", ".") if nd == 0 else f"{x:.{nd}f}".replace(".", ",")


def pct(m):
    return f"{m * 100:.1f}%".replace(".", ",")


def new_chart(title, xlabel, labels):
    fig, ax = plt.subplots(figsize=(5.6, 6.2))
    ax.set_title(title, fontweight="bold", pad=12)
    ax.set_xlabel(xlabel, fontstyle="italic", fontsize=12)
    ax.set_ylabel("Runtime (ms)", fontstyle="italic", fontsize=12)
    ax.set_xticks(range(len(labels)))
    ax.set_xticklabels(labels)
    ax.set_xlim(0, len(labels) - 1)
    ax.set_yscale("log")
    ax.yaxis.set_major_locator(LogLocator(base=10))
    ax.yaxis.set_minor_formatter(NullFormatter())
    ax.yaxis.set_major_formatter(FuncFormatter(lambda v, _: num(v, 0)))
    ax.grid(True, which="major", linestyle=":", color="gray")
    return fig, ax


def finish(fig, ax, values, path):
    vals = [v for v in values if v and v > 0]
    if vals:
        ax.set_ylim(10 ** math.floor(math.log10(min(vals))), 10 ** math.ceil(math.log10(max(vals))))
    ax.legend(loc="lower right", frameon=False)
    fig.tight_layout()
    fig.savefig(path, dpi=150)
    plt.close(fig)


line_a = dict(color="blue", marker="s", markerfacecolor="white", lw=1.5, clip_on=False, zorder=3)
line_b = dict(color="red", marker="o", markerfacecolor="white", lw=1.5, clip_on=False, zorder=3)

df = pd.read_csv(f"{OUT}/timings.csv").dropna()
g = df.groupby(["version", "dataset", "mincf", "threads"], as_index=False)["ms"].median()
dsets = [d for d in ORDER if d in set(g.dataset)] + sorted(set(g.dataset) - set(ORDER))
seq = g[g.version == "sequential"]
omp = g[g.version == "openmp"]
saved = []

# Biểu đồ 1 + Bảng 1: runtime theo ngưỡng
t1 = ["### Bảng 1. Thời gian chạy theo ngưỡng mincf (tuần tự và OpenMP 2 luồng)", "",
      "| Dataset | mincf | Tuần tự (ms) | OpenMP 2 luồng (ms) | Speedup |", "|---|---|---|---|---|"]
for d in dsets:
    s = seq[seq.dataset == d].set_index("mincf").ms
    o = omp[(omp.dataset == d) & (omp.threads == 2)].set_index("mincf").ms
    ms_ = sorted(set(s.index) | set(o.index), reverse=True)         # mincf lớn (nhanh) bên trái
    fig, ax = new_chart(d, "mincf", [pct(m) for m in ms_])
    ax.plot([i for i, m in enumerate(ms_) if m in s.index], [s[m] for m in ms_ if m in s.index], label="Tuần tự", **line_a)
    ax.plot([i for i, m in enumerate(ms_) if m in o.index], [o[m] for m in ms_ if m in o.index], label="OpenMP 2 luồng", **line_b)
    path = f"{OUT}/runtime_{d.lower()}.png"
    finish(fig, ax, list(s) + list(o), path)
    saved.append(path)
    for m in sorted(ms_):
        ts, to = s.get(m), o.get(m)
        sp = num(ts / to) if ts and to else "-"
        t1.append(f"| {d} | {pct(m)} | {num(ts, 0) if ts else '-'} | {num(to, 0) if to else '-'} | {sp} |")

# Biểu đồ 2 + Bảng 2: runtime theo số luồng ở ngưỡng gốc
t2 = ["### Bảng 2. Thời gian chạy, speedup và efficiency theo số luồng (ngưỡng gốc)", "",
      "| Dataset | Bản | Số luồng | Thời gian (ms) | Speedup | Efficiency |", "|---|---|---|---|---|---|"]
for d in dsets:
    m = g[g.dataset == d].mincf.min()                                  # ngưỡng gốc = mincf nhỏ nhất
    ts = seq[(seq.dataset == d) & (seq.mincf == m)].ms
    if ts.empty:
        continue
    ts = float(ts.iloc[0])
    o = omp[(omp.dataset == d) & (omp.mincf == m)].sort_values("threads")
    ps = [1] + list(o.threads)
    fig, ax = new_chart(f"{d} (mincf = {pct(m)})", "số luồng", ["1 (tuần tự)"] + [str(p) for p in o.threads])
    ax.plot(range(len(ps)), [ts] + list(o.ms), label="OpenMP", **line_a)
    ax.plot(range(len(ps)), [ts / p for p in ps], linestyle="--", label="Lý tưởng (T tuần tự / p)",
            **{k: v for k, v in line_b.items() if k != "lw"}, lw=1)
    path = f"{OUT}/threads_{d.lower()}.png"
    finish(fig, ax, [ts] + list(o.ms) + [ts / p for p in ps], path)
    saved.append(path)
    t2.append(f"| {d} ({pct(m)}) | Tuần tự | 1 | {num(ts, 0)} | 1,00 | 1,00 |")
    for p, t in zip(o.threads, o.ms):
        t2.append(f"| {d} ({pct(m)}) | OpenMP | {p} | {num(t, 0)} | {num(ts / t)} | {num(ts / t / p)} |")

text = "\n".join(t1) + "\n\n" + "\n".join(t2) + "\n"
open(f"{OUT}/results_table.md", "w", encoding="utf-8").write(text)
print(text)
print("Đã lưu:", ", ".join(saved + [f"{OUT}/results_table.md"]))
