#!/usr/bin/env python3
"""
공식 그림이 없는 텍스트 아이콘을 공식 아이콘을 바탕으로 만든다 -> tools/icons_extra/*.png (git에 넣는다)

  python tools/make_icons.py [아카이브 폴더]

- 《ターン２回》·《ゲーム１回》·《ゲーム２回》: 《ターン１回》(turn_01) 그림의 글자·숫자를 바꿔 그린다
- 【クロス自】: 【クロス出】(arrival_cross)의 X 부분을 【自】 색으로 바꾸고 【自】(auto)를 붙인다
- 《ダウン》·《ガードアイコン》·《ビートアイコン》: 【ライド】처럼 검은 띠에 흰 글자(어두운 화면용 흰 테두리)
- 코스트 줄용 색 아이콘(cost_<색>): 텍스트 아이콘을 카드 왼쪽 위 코스트처럼 진한 그라데이션 + 어두운 테두리로
tools/copy_icons.py가 이 폴더의 그림도 icons/에 복사하고 icons.json에 넣는다. 글꼴은 Windows의 Yu Gothic Bold
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ARCHIVE = Path(sys.argv[1] if len(sys.argv) > 1 else r"D:\Claude Workspace\WixossArchive")
SRC = ARCHIVE / "guides" / "mirror" / "products" / "wixoss" / "img" / "card" / "icon"
OUT = ROOT / "tools" / "icons_extra"
FONT = r"C:\Windows\Fonts\YuGothB.ttc"
DARK = (35, 24, 21, 255)
GRAY = (114, 113, 113, 255)
WHITE = (255, 255, 255, 255)


def src(name):
    return Image.open(SRC / f"icon_txt_{name}.png").convert("RGBA")


def text_center(d, box, text, size, fill):
    f = ImageFont.truetype(FONT, size)
    l, t, r, b = d.textbbox((0, 0), text, font=f)
    x0, y0, x1, y1 = box
    d.text(((x0 + x1 - (r - l)) / 2 - l, (y0 + y1 - (b - t)) / 2 - t), text, font=f, fill=fill)


def count_icon(label, digit):
    # 《ターン１回》: 흰 바탕 둥근 상자, 회색 글자 + 검은 숫자(오른쪽 x 133~168)
    im = src("turn_01")
    d = ImageDraw.Draw(im)
    if label != "ターン":
        d.rectangle((9, 11, 127, 67), fill=WHITE)  # 테두리(8~10, 68~70)는 남긴다
        text_center(d, (9, 11, 127, 67), label, 40, GRAY)
    if digit != "1":
        # 「1」은 테두리 밖으로 튀어나와 있어 그 자리를 비우고 테두리(위 8~10, 아래 68~70)를 다시 그린다
        d.rectangle((120, 0, 177, 7), fill=(0, 0, 0, 0))  # 「1」이 튀어나온 위·아래(오른쪽 둥근 끝은 8~70 안)
        d.rectangle((120, 71, 177, 74), fill=(0, 0, 0, 0))
        d.rectangle((132, 11, 168, 67), fill=WHITE)
        d.rectangle((120, 8, 168, 10), fill=DARK)
        d.rectangle((120, 68, 168, 70), fill=DARK)
        d.rectangle((120, 7, 168, 7), fill=DARK[:3] + (96,))  # 테두리 바깥 반투명 줄
        d.rectangle((120, 71, 168, 71), fill=DARK[:3] + (96,))
        text_center(d, (130, 11, 170, 67), digit, 56, DARK)
    return im


def auto_cross():
    base = src("arrival_cross")
    auto = src("auto")
    blue, orange = (33, 84, 164), auto.getpixel((50, 10))[:3]
    x_part = base.crop((0, 0, base.width - auto.width, base.height))
    px = x_part.load()
    for y in range(x_part.height):
        for x in range(x_part.width):
            r, g, b, a = px[x, y]
            k = max(0.0, min(1.0, (255 - r) / (255 - blue[0])))  # 파랑 정도(흰 X와 섞인 가장자리 포함)
            px[x, y] = tuple(round(255 * (1 - k) + c * k) for c in orange) + (a,)
    out = Image.new("RGBA", (base.width, base.height), (0, 0, 0, 0))
    out.paste(x_part, (0, 0))
    out.paste(auto, (x_part.width, 0), auto)
    return out


def banner(text):
    # 【ライド】처럼 기울어진 검은 띠에 흰 글자
    f = ImageFont.truetype(FONT, 44)
    w = int(ImageDraw.Draw(Image.new("RGBA", (1, 1))).textlength(text, font=f)) + 56
    im = Image.new("RGBA", (w, 75), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # 어두운 화면에서도 보이게 흰 테두리(3px)
    d.polygon([(14, 6), (w - 1, 6), (w - 15, 69), (0, 69)], fill=WHITE)
    d.polygon([(17, 9), (w - 5, 9), (w - 18, 66), (4, 66)], fill=DARK)
    text_center(d, (8, 6, w - 8, 69), text, 44, WHITE)
    return im


# 코스트 줄용 색 아이콘: 카드 왼쪽 위 코스트처럼 진한 색 그라데이션 + 어두운 테두리
COST_COLORS = {  # 밝은 쪽, 어두운 쪽
    "white": ((255, 248, 220), (196, 170, 110)), "red": ((250, 120, 70), (170, 30, 20)),
    "blue": ((150, 220, 255), (30, 110, 190)), "green": ((170, 225, 120), (40, 130, 50)),
    "black": ((200, 150, 220), (90, 40, 120)), "null": ((250, 250, 250), (165, 165, 170)),
}


def cost_icon(name):
    flat = src(name)
    light, dark = COST_COLORS[name]
    w, h = flat.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fp, op = flat.load(), out.load()
    cx, cy, r = (w - 1) / 2, (h - 1) / 2, min(w, h) / 2
    for y in range(h):
        for x in range(w):
            pr, pg, pb, a = fp[x, y]
            if a == 0: continue
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 / r
            if d > 0.86:  # 테두리
                op[x, y] = DARK[:3] + (a,)
                continue
            k = max(0.0, min(1.0, (pr + pg + pb - 3 * 35) / (3 * 200)))  # 1 = 바탕, 0 = 기호
            t = max(0.0, min(1.0, 0.5 + ((x - cx) + (y - cy)) / (2.2 * r)))  # 왼쪽 위가 밝게
            fill = tuple(round(l * (1 - t) + dk * t) for l, dk in zip(light, dark))
            op[x, y] = tuple(round(DARK[i] * (1 - k) + fill[i] * k) for i in range(3)) + (a,)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = {
        "turn_02": count_icon("ターン", "2"),
        "game_01": count_icon("ゲーム", "1"),
        "game_02": count_icon("ゲーム", "2"),
        "auto_cross": auto_cross(),
        "down": banner("ダウン"),
        "guard": banner("ガード"),
        "beat": banner("ビート"),
    }
    for c in COST_COLORS: made["cost_" + c] = cost_icon(c)
    for name, im in made.items():
        im.save(OUT / f"{name}.png")
    print(f"아이콘 {len(made)}개 -> {OUT}")


if __name__ == "__main__":
    main()
