#!/usr/bin/env python3
"""工房の見本（src/shared/Templates.luau）を確かめる小さなスクリプト（ゲームには入らない）。

- 部品の数（最初の上限 6 をこえていないか）
- 大きさ 0.5〜4・位置 ±3 の範囲内で、どちらも 0.5 きざみか
  （外れていると保存時に ItemBuilder.Validate が寄せてしまい、見本と形が変わる）
- 名前の重複、NEW の印の数

使い方: python3 tools/check_templates.py   （問題があれば終了コード 1）
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = (ROOT / "src/shared/Templates.luau").read_text(encoding="utf-8")
MAX_PARTS, SIZE_MIN, SIZE_MAX, POS_LIMIT, STEP = 6, 0.5, 4, 3, 0.5

CALL = re.compile(r'p\("(\w+)", "(\w+)", "(\w+)", \{([^}]*)\}, \{([^}]*)\}')
problems = []
names = []
new_count = 0
# 各見本は「name = "..."」から次の「name = "...」の手前まで
chunks = re.split(r'\n\t\t(?=name = ")', SRC)[1:]
for chunk in chunks:
    name = re.match(r'name = "([^"]+)"', chunk).group(1)
    names.append(name)
    if re.search(r'\n\t\tnew = true', chunk):
        new_count += 1
    parts = CALL.findall(chunk)
    if not parts:
        problems.append(f"{name}: 部品が読めない")
    if len(parts) > MAX_PARTS:
        problems.append(f"{name}: 部品が {len(parts)} 個（上限 {MAX_PARTS}）")
    for shape, color, material, size, pos in parts:
        for v in (float(x) for x in size.split(",")):
            if not (SIZE_MIN <= v <= SIZE_MAX) or (v / STEP) % 1:
                problems.append(f"{name}: 大きさ {{{size.strip()}}}")
                break
        for v in (float(x) for x in pos.split(",")):
            if abs(v) > POS_LIMIT or (v / STEP) % 1:
                problems.append(f"{name}: 位置 {{{pos.strip()}}}")
                break

dups = sorted({n for n in names if names.count(n) > 1})
if dups:
    problems.append("名前の重複: " + ", ".join(dups))
print(f"見本 {len(names)} 種類・NEW {new_count} 個")
for p in problems:
    print("NG", p)
sys.exit(1 if problems else 0)
