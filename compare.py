#!/usr/bin/env python3
#So 2 file output của chương trình MCoR-Miner: tập CoR và tập MCoR (kèm support) có giống nhau không.
#Thứ tự không quan trọng (bản MPI in theo thứ tự khác).
#Dùng: python3 compare.py out_goc.txt out_moi.txt

import sys


def load(path):
    lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    res = {}
    # tiêu đề tiếng Hán (code gốc) hoặc tiếng Việt (bản đã đổi output)
    for key, heads in (("CoR", ("全部共生频繁模式", "(CoR):")), ("MCoR", ("最大共生频繁模式", "(MCoR):"))):
        i = next(j for j, ln in enumerate(lines) if any(h in ln for h in heads))
        n = int(lines[i + 1].strip())                      # dòng ngay sau tiêu đề là số pattern
        res[key] = {ln.replace(" ", "") for ln in lines[i + 2:i + 2 + n]}   # "ea:  2012" -> "ea:2012"
    return res


a, b = load(sys.argv[1]), load(sys.argv[2])
ok = True
for k in ("CoR", "MCoR"):
    same = a[k] == b[k]
    ok &= same
    print(f"{k:5s}: {len(a[k]):5d} vs {len(b[k]):5d}  -> {'giống' if same else 'KHÁC'}")
sys.exit(0 if ok else 1)
