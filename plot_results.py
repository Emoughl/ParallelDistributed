#!/usr/bin/env python3
#Đọc results/experiments/timings.csv, tính speedup và efficiency, vẽ biểu đồ và in bảng cho báo cáo.
#Dùng: python3 plot_results.py      (cần: pip3 install pandas matplotlib)
#Speedup S = T_tuần_tự / T_p, Efficiency E = S / p (dùng median các lần lặp).

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

df = pd.read_csv("results/experiments/timings.csv")
g = df.groupby(["version", "workload", "workers"], as_index=False)["ms"].median()
ten = {"A": "Workload A: MSNBC6", "B": "Workload B: GAMESALE", "C": "Workload C: MOVIE"}
lines = ["| Workload | Bản | Worker | Thời gian (ms) | Speedup | Efficiency |", "|---|---|---|---|---|---|"]
wls = sorted(g.workload.unique())
fig, axes = plt.subplots(1, len(wls), figsize=(5.5 * len(wls), 4.2), squeeze=False)
for ax, wl in zip(axes[0], wls):
    t1 = float(g[(g.version == "sequential") & (g.workload == wl)].ms.iloc[0])
    lines.append(f"| {wl} | tuần tự | 1 | {t1:.0f} | 1,00 | 1,00 |")
    pmax = 1
    for ver, label in [("openmp", "OpenMP")]:
        d = g[(g.version == ver) & (g.workload == wl)].sort_values("workers")
        s = t1 / d.ms
        ax.plot(d.workers, s, marker="o", label=label)
        for w, t, sp in zip(d.workers, d.ms, s):
            lines.append(f"| {wl} | {label} | {w} | {t:.0f} | {sp:.2f} | {sp / w:.2f} |".replace(".", ","))
        pmax = max(pmax, d.workers.max())
    ax.plot([1, pmax], [1, pmax], "k--", lw=1, label="lý tưởng")
    ax.set(title=ten[wl], xlabel="số thread", ylabel="speedup")
    ax.set_xticks(sorted(g[g.workload == wl].workers.unique()))
    ax.legend()
fig.tight_layout()
fig.savefig("results/experiments/speedup.png", dpi=150)
open("results/experiments/results_table.md", "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("\n".join(lines))
print("\nĐã lưu results/experiments/speedup.png và results/experiments/results_table.md")
