#!/usr/bin/env python3
"""
AI 학습(wx_runner --train) 진행 보기. 2초마다 ai/reports/progress.json과 gen-*.md를 읽는다.

  python tools/train_monitor.py [보고서 폴더]

보여 주는 것: 이번 세대 진행 막대·남은 시간, 후보 쌍 승률, 세대별 검증 승률 그래프(신뢰 하한 막대)와 채택 여부.
채택 기준은 검증 승률의 신뢰 하한이 50%를 넘는 것(학습이 자리를 바꿔 두 번씩 두고 계산한다)
학습에는 아무 영향도 주지 않는다(파일을 읽기만 한다)
"""
import json
import re
import sys
import time
import tkinter as tk
from pathlib import Path
from tkinter import ttk

ROOT = Path(__file__).resolve().parent.parent
REPORTS = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "ai" / "reports"

BG, FG, DIM, OK, NO, LINE, BUILT = "#1b1d24", "#e6e6e6", "#8a8f9c", "#5cc87a", "#e07a6a", "#6aa8ff", "#c8a85c"


def read_progress():
    try:
        return json.loads((REPORTS / "progress.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def read_generations():
    """gen-N.md마다 (세대, 검증 %, 구축덱 %, 채택, 신뢰 하한 % 또는 None)"""
    out = []
    for p in REPORTS.glob("gen-*.md"):
        m = re.match(r"gen-(\d+)\.md", p.name)
        if not m:
            continue
        t = p.read_text(encoding="utf-8")
        v = re.search(r"학습 덱 풀 \d+판 \*\*([\d.]+)%\*\*, 구축덱 풀 \d+판 ([\d.]+)%", t)
        lo = re.search(r"신뢰 하한[^:]*: (-?[\d.]+)%", t)
        if v:
            out.append((int(m.group(1)), float(v.group(1)), float(v.group(2)), "**채택**" in t,
                        float(lo.group(1)) if lo else None))
    return sorted(out)


def fmt_time(sec):
    sec = int(max(sec, 0))
    return f"{sec // 3600}시간 {sec % 3600 // 60}분" if sec >= 3600 else f"{sec // 60}분 {sec % 60}초"


class Monitor:
    def __init__(self, root):
        self.root = root
        root.title("AI 학습 진행")
        root.configure(bg=BG)
        root.geometry("720x560")
        style = ttk.Style()
        style.theme_use("clam")
        style.configure("TProgressbar", troughcolor="#2a2d37", background=LINE, thickness=16)
        self.title = tk.Label(root, font=("Malgun Gothic", 15, "bold"), bg=BG, fg=FG, anchor="w")
        self.title.pack(fill="x", padx=16, pady=(14, 2))
        self.sub = tk.Label(root, font=("Malgun Gothic", 10), bg=BG, fg=DIM, anchor="w")
        self.sub.pack(fill="x", padx=16)
        self.bar = ttk.Progressbar(root, maximum=1000)
        self.bar.pack(fill="x", padx=16, pady=8)
        self.pairs = tk.Label(root, font=("Consolas", 10), bg=BG, fg=FG, anchor="w", justify="left")
        self.pairs.pack(fill="x", padx=16)
        tk.Label(root, text="세대별 검증 승률(새 챔피언 대 옛 챔피언)", font=("Malgun Gothic", 11, "bold"), bg=BG, fg=FG,
                 anchor="w").pack(fill="x", padx=16, pady=(12, 0))
        self.chart = tk.Canvas(root, bg=BG, highlightthickness=0, height=230)
        self.chart.pack(fill="both", expand=True, padx=16, pady=(4, 4))
        self.legend = tk.Label(root, font=("Malgun Gothic", 9), bg=BG, fg=DIM, anchor="w",
                               text="파랑: 학습 덱 풀(세로 막대 아래 끝 = 신뢰 하한)   노랑: 구축덱 풀(참고)   하한이 50% 선을 넘으면 채택   ● 채택  ○ 채택 안 함")
        self.legend.pack(fill="x", padx=16, pady=(0, 10))
        self.refresh()

    def refresh(self):
        p = read_progress()
        gens = read_generations()
        if p:
            frac = p["done"] / p["total"] if p.get("total") else 0
            self.title.config(text=f"세대 {p['generation']}  ({p['first']}~{p['last']} 중)  ·  {p['stage']}")
            elapsed = p["now"] - p["started"]
            # 이번 실행에서 끝낸 세대 + 이번 세대 진행 비율로 한 세대 시간을 어림한다
            done_units = (p["generation"] - p["first"]) + (1 if p["stage"] in ("다음 세대", "끝") else frac)
            total_units = p["last"] - p["first"] + 1
            left = elapsed / done_units * (total_units - done_units) if done_units > 0 else 0
            stale = time.time() - p["now"]
            self.sub.config(text=f"이번 세대 {p['done']}/{p['total']}판  ·  경과 {fmt_time(elapsed)}  ·  남은 시간 약 {fmt_time(left)}"
                            + (f"  ·  ({int(stale)}초 동안 갱신 없음)" if stale > 60 and p["stage"] != "끝" else ""))
            self.bar["value"] = 1000 * (1 if p["stage"] == "끝" else frac)
            rows = ["후보 쌍  +흔들기  -흔들기  (챔피언 상대 승률)"]
            for i, (a, b) in enumerate(p.get("pairs", [])):
                rows.append(f"  {i + 1:>2}     {a * 100:5.1f}%   {b * 100:5.1f}%")
            self.pairs.config(text="\n".join(rows))
        else:
            self.title.config(text="진행 파일 없음")
            self.sub.config(text=f"{REPORTS / 'progress.json'} 를 기다리는 중(wx_runner --train 을 돌리면 생긴다)")
        self.draw(gens)
        self.root.after(2000, self.refresh)

    def draw(self, gens):
        c = self.chart
        c.delete("all")
        w, h = max(c.winfo_width(), 200), max(c.winfo_height(), 120)
        left, right, top, bottom = 44, 12, 10, 26
        lo, hi = 40.0, 70.0
        if gens:
            lo = min(lo, min(min(g[1], g[2], g[4] if g[4] is not None else 100) for g in gens) - 2)
            hi = max(hi, max(max(g[1], g[2]) for g in gens) + 2)

        def y(v):
            return top + (hi - v) / (hi - lo) * (h - top - bottom)

        for v in range(int(lo // 5 * 5) + 5, int(hi) + 1, 5):
            c.create_line(left, y(v), w - right, y(v), fill="#2a2d37")
            c.create_text(left - 6, y(v), text=f"{v}%", fill=DIM, anchor="e", font=("Consolas", 9))
        c.create_line(left, y(50), w - right, y(50), fill=OK, dash=(4, 3))
        if not gens:
            c.create_text(w / 2, h / 2, text="아직 끝난 세대가 없다", fill=DIM, font=("Malgun Gothic", 10))
            return
        n = len(gens)

        def x(i):
            return left + (i + 0.5) * (w - left - right) / n

        for key, color in ((2, BUILT), (1, LINE)):
            pts = [(x(i), y(g[key])) for i, g in enumerate(gens)]
            if len(pts) > 1:
                c.create_line(*[v for p in pts for v in p], fill=color, width=2)
        for i, g in enumerate(gens):
            if g[4] is not None:  # 신뢰 하한까지 막대
                c.create_line(x(i), y(g[1]), x(i), y(g[4]), fill=LINE, width=3)
            r = 5
            c.create_oval(x(i) - r, y(g[1]) - r, x(i) + r, y(g[1]) + r, outline=LINE, width=2,
                          fill=LINE if g[3] else BG)
            c.create_text(x(i), h - bottom + 12, text=str(g[0]), fill=OK if g[3] else DIM, font=("Consolas", 9))
            c.create_text(x(i), y(g[1]) - 12, text=f"{g[1]:.1f}", fill=FG, font=("Consolas", 8))


if __name__ == "__main__":
    root = tk.Tk()
    Monitor(root)
    root.mainloop()
