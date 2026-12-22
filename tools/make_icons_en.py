#!/usr/bin/env python3
"""
글자가 든 텍스트 아이콘의 영어판을 만든다 -> tools/icons_en/*.png (git에 넣는다)

  python tools/make_icons_en.py [아카이브 폴더]

tools/make_icons_ko.py와 같은 방법(일본어 글자 자리를 지우고 같은 모양으로 다시 쓴다). 영어 낱말은 한 글자보다 길어서,
장평을 80%까지 줄여도 안 들어가면 글자 칸 안의 한 열을 되풀이해 그림을 옆으로 늘린다(바탕은 단색·세로 그라데이션이라 이어진다).
tools/copy_icons.py가 <출력 폴더>/lang/en/icons/에 복사한다. 글자는 tools/icon_codes_en.json을 따른다. 글꼴은 Arial Black(없으면 Noto Sans Bold)
"""
from pathlib import Path

from PIL import Image

import make_icons_ko as ko

FONTS = [r"C:\Windows\Fonts\ariblk.ttf", r"C:\Windows\Fonts\NotoSans-Bold.ttf", r"C:\Windows\Fonts\arialbd.ttf"]
ko.FONT = next(f for f in FONTS if Path(f).exists())
OUT = ko.ROOT / "tools" / "icons_en"
MIN_SQUEEZE = 0.8


def widen(im, x, extra):
    # x열을 extra번 되풀이해 넣는다
    if extra <= 0:
        return im
    out = Image.new("RGBA", (im.width + extra, im.height), (0, 0, 0, 0))
    out.paste(im.crop((0, 0, x, im.height)), (0, 0))
    col = im.crop((x, 0, x + 1, im.height))
    for i in range(extra):
        out.paste(col, (x + i, 0))
    out.paste(im.crop((x, 0, im.width, im.height)), (x + extra, 0))
    return out


def fit(im, layer, box):
    # 글자 높이를 칸에 맞추고, 장평 80%로도 넓으면 그림을 늘린다. 늘린 그림을 돌려준다
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    need = round(layer.width * bh / layer.height * MIN_SQUEEZE)
    extra = max(0, need - bw)
    im = widen(im, x0 + bw // 2, extra)
    ko.place(im, layer, (x0, y0, x1 + extra, y1))
    return im


def ability(name, word, erase_box, text_box):
    im = ko.load(name)
    ko.solid(im, erase_box, (erase_box[0] + 2, 4))
    return fit(im, ko.text_layer(word, ko.WHITE), text_box)


def label(name, text, erase_box, text_box, fill=ko.WHITE, stroke=0, how=ko.erase):
    im = ko.load(name)
    if how is ko.erase:
        ko.erase(im, erase_box)
    else:
        ko.solid(im, erase_box, (erase_box[0] + 1, erase_box[1] + 1))
    return fit(im, ko.text_layer(text, fill, stroke * 120 // 38), text_box)


def team(name, text, erase_box, text_box):
    im = ko.load(name)
    ko.team_bg(im, erase_box[0], erase_box[2])
    return fit(im, ko.team_text(text), text_box)


def counter(name, text):
    im = ko.load(name)
    from PIL import ImageDraw
    ImageDraw.Draw(im).rectangle((9, 11, 127, 67), fill=ko.WHITE)
    return fit(im, ko.text_layer(text, ko.GRAY), (16, 20, 120, 58))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = {}
    for base, word in (("arrival", "Enter"), ("auto", "Auto"), ("regular", "Constant"), ("starting", "Action")):
        made[base] = ability(base, word, (4, 6, 74, 69), (12, 9, 70, 66))
        for kind in ("cross", "team"):
            made[f"{base}_{kind}"] = ability(f"{base}_{kind}", word, (72, 6, 138, 69), (78, 9, 136, 66))
    made["chain"] = label("chain", "Chain", (10, 13, 198, 66), (22, 16, 186, 62), ko.DARK, how=ko.solid)
    made["my_turn"] = label("my_turn", "Your Turn", (20, 13, 252, 64), (30, 16, 242, 59), how=ko.solid)
    made["opponent_turn"] = label("opponent_turn", "Opponent's Turn", (20, 13, 252, 64), (30, 16, 242, 59), how=ko.solid)
    made["ride"] = label("ride", "Ride", (28, 14, 180, 60), (34, 17, 176, 57), how=ko.solid)
    made["decoration"] = label("decoration", "Decore", (22, 9, 150, 62), (28, 12, 148, 59), how=ko.solid)
    made["recollect"] = label("recollect", "Recollect", (44, 8, 232, 66), (48, 14, 230, 60), ko.DARK, how=ko.solid)
    made["cross"] = label("cross", "Cross", (50, 14, 215, 61), (54, 15, 212, 60), stroke=5)
    made["phase_main"] = label("phase_main", "Main Phase", (16, 14, 270, 61), (20, 16, 266, 59), stroke=5)
    made["phase_attack"] = label("phase_attack", "Attack Phase", (16, 14, 258, 61), (20, 16, 254, 59), stroke=5)
    made["phase_spell"] = label("phase_spell", "Spell Cut-In", (16, 14, 258, 61), (20, 16, 254, 59), stroke=5)
    made["harmony"] = label("harmony", "Harmony", (28, 12, 290, 63), (40, 14, 280, 61), stroke=5)
    made["accessories"] = label("accessories", "Acce", (84, 18, 194, 54), (92, 19, 188, 53), stroke=4)
    made["rise_02"] = label("rise_02", "Rise", (44, 16, 170, 57), (48, 17, 166, 56), stroke=4)
    made["team"] = team("team", "Team", (70, 0, 226, 74), (84, 3, 222, 71))
    made["dreamteam"] = team("dreamteam", "Dream Team", (70, 0, 362, 74), (76, 3, 362, 71))
    made["beat"], made["down"], made["guard"] = ko.banner("Beat"), ko.banner("Down"), ko.banner("Guard")
    for name, lab in (("turn_01", "Turn"), ("turn_02", "Turn"), ("game_01", "Game"), ("game_02", "Game")):
        made[name] = counter(name, lab)
    for name, im in made.items():
        im.save(OUT / f"{name}.png")
    print(f"영어 아이콘 {len(made)}개 -> {OUT}")


if __name__ == "__main__":
    main()
