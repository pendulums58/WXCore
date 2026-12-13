#!/usr/bin/env python3
"""
글자가 든 텍스트 아이콘의 한국어판을 만든다 -> tools/icons_ko/*.png (git에 넣는다)

  python tools/make_icons_ko.py [아카이브 폴더]

공식 그림(아카이브)·tools/icons_extra/의 그림에서 일본어 글자 자리를 지우고(위·아래 바탕을 세로로 이어 칠한다)
한글을 같은 모양(단색·외곽선·팀 테두리)으로 다시 쓴다. 파일 이름은 원래 그림과 같다.
tools/copy_icons.py가 <출력 폴더>/lang/ko/icons/에 복사하고, 프레임은 표시 언어가 ko면 그쪽 그림을 먼저 쓴다.
글자는 tools/icon_codes_ko.json의 한글 코드를 따른다. 글꼴은 Noto Sans KR Black(없으면 맑은 고딕 Bold)
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ARCHIVE = Path(sys.argv[1] if len(sys.argv) > 1 else r"D:\Claude Workspace\WixossArchive")
SRC = ARCHIVE / "guides" / "mirror" / "products" / "wixoss" / "img" / "card" / "icon"
EXTRA = ROOT / "tools" / "icons_extra"
OUT = ROOT / "tools" / "icons_ko"
FONTS = [r"C:\Windows\Fonts\NotoSansKR-Black.ttf", r"C:\Windows\Fonts\malgunbd.ttf"]
FONT = next(f for f in FONTS if Path(f).exists())
WHITE, BLACK, DARK, GRAY = (255, 255, 255, 255), (0, 0, 0, 255), (35, 24, 21, 255), (114, 113, 113, 255)


def load(name):
    p = SRC / f"icon_txt_{name}.png"
    return Image.open(p if p.exists() else EXTRA / f"{name}.png").convert("RGBA")


def erase(im, box):
    # box 안을 위(y0-1)·아래(y1+1) 줄 색을 세로로 이어 칠한다(단색·세로 그라데이션 바탕). 투명도는 그대로
    x0, y0, x1, y1 = box
    px = im.load()
    for x in range(x0, x1 + 1):
        top, bot = px[x, max(y0 - 1, 0)], px[x, min(y1 + 1, im.height - 1)]
        for y in range(y0, y1 + 1):
            t = (y - y0 + 1) / (y1 - y0 + 2)
            a = px[x, y][3]
            px[x, y] = tuple(round(top[i] * (1 - t) + bot[i] * t) for i in range(3)) + (a,)


def solid(im, box, at):
    # 단색 바탕: box 안을 at 자리의 색으로(가장자리 안티에일리어스 글자까지 지운다)
    x0, y0, x1, y1 = box
    c = im.getpixel(at)[:3]
    px = im.load()
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            px[x, y] = c + (px[x, y][3],)


def text_layer(text, fill, stroke=0, stroke_fill=BLACK, size=120):
    f = ImageFont.truetype(FONT, size)
    l, t, r, b = ImageDraw.Draw(Image.new("RGBA", (1, 1))).textbbox((0, 0), text, font=f, stroke_width=stroke)
    im = Image.new("RGBA", (r - l + 4, b - t + 4), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((2 - l, 2 - t), text, font=f, fill=fill, stroke_width=stroke, stroke_fill=stroke_fill)
    return im.crop(im.getbbox())


def place(im, layer, box):
    # box 높이에 맞추고, 넓으면 가로만 줄인다(공식 아이콘도 긴 글자는 장평을 줄인다)
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    w = round(layer.width * bh / layer.height)
    layer = layer.resize((min(w, bw), bh), Image.LANCZOS)
    im.alpha_composite(layer, (x0 + (bw - layer.width) // 2, y0))


def team_text(text, size=120):
    # 팀 아이콘 글자: 흰 바탕 글자 + 왼쪽 자홍 → 오른쪽 파랑 테두리 + 바깥 흰 테두리
    outer = text_layer(text, WHITE, 26, WHITE, size)
    mid = text_layer(text, BLACK, 13, BLACK, size)
    inner = text_layer(text, WHITE, 0, WHITE, size)
    out = Image.new("RGBA", outer.size, (0, 0, 0, 0))
    out.alpha_composite(outer)
    grad = Image.new("RGBA", mid.size)
    gp = grad.load()
    left, right = (170, 20, 80), (25, 70, 190)
    for x in range(mid.width):
        t = x / max(1, mid.width - 1)
        c = tuple(round(left[i] * (1 - t) + right[i] * t) for i in range(3)) + (255,)
        for y in range(mid.height):
            gp[x, y] = c
    grad.putalpha(mid.getchannel("A"))
    out.alpha_composite(grad, ((outer.width - mid.width) // 2, (outer.height - mid.height) // 2))
    out.alpha_composite(inner, ((outer.width - inner.width) // 2, (outer.height - inner.height) // 2))
    return out


def ability(name, char, erase_box, text_box):
    im = load(name)
    solid(im, erase_box, (erase_box[0] + 2, 4))
    place(im, text_layer(char, WHITE), text_box)
    return im


def banner(text):
    # make_icons.py의 banner와 같은 모양(검은 띠에 흰 글자, 흰 테두리)
    f = ImageFont.truetype(FONT, 40)
    w = int(ImageDraw.Draw(Image.new("RGBA", (1, 1))).textlength(text, font=f)) + 64
    im = Image.new("RGBA", (w, 75), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(14, 6), (w - 1, 6), (w - 15, 69), (0, 69)], fill=WHITE)
    d.polygon([(17, 9), (w - 5, 9), (w - 18, 66), (4, 66)], fill=DARK)
    place(im, text_layer(text, WHITE), (22, 18, w - 22, 56))
    return im


def counter(name, label):
    # 《ターン１回》 모양: 왼쪽 흰 칸(x 9~127)의 회색 글자만 바꾼다
    im = load(name)
    ImageDraw.Draw(im).rectangle((9, 11, 127, 67), fill=WHITE)
    place(im, text_layer(label, GRAY), (16, 20, 120, 58))
    return im


def label(name, text, erase_box, text_box, fill=WHITE, stroke=0, how=erase):
    im = load(name)
    if how is erase:
        erase(im, erase_box)
    else:
        solid(im, erase_box, (erase_box[0] + 1, erase_box[1] + 1))
    place(im, text_layer(text, fill, stroke * 120 // 38), text_box)
    return im


def team_bg(im, x0, x1, ref_x=68):
    # 팀 아이콘 바탕: 자홍 → 파랑 가로 그라데이션 + 흰 테두리 줄. 세로 모양(흰 정도)은 글자 없는 ref_x 열에서 가져온다
    px = im.load()
    left, right = px[ref_x, 37][:3], px[im.width - 14, 37][:3]
    base = px[ref_x, 37][1]  # 바탕의 초록 값(흰 테두리일수록 255)
    white = [max(0.0, min(1.0, (px[ref_x, y][1] - base) / (255 - base))) for y in range(im.height)]
    for x in range(x0, x1 + 1):
        t = (x - ref_x) / (im.width - 14 - ref_x)
        c = [left[i] * (1 - t) + right[i] * t for i in range(3)]
        for y in range(im.height):
            px[x, y] = tuple(round(c[i] * (1 - white[y]) + 255 * white[y]) for i in range(3)) + (px[x, y][3],)


def team(name, text, erase_box, text_box):
    im = load(name)
    team_bg(im, erase_box[0], erase_box[2])
    place(im, team_text(text), text_box)
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = {}
    # 【出】【自】【常】【起】과 크로스·팀판: 글자 칸은 단색, 오른쪽 화살표 앞까지
    for base, ch in (("arrival", "출"), ("auto", "자"), ("regular", "상"), ("starting", "기")):
        made[base] = ability(base, ch, (4, 6, 74, 69), (12, 9, 70, 66))
        for kind in ("cross", "team"):
            made[f"{base}_{kind}"] = ability(f"{base}_{kind}", ch, (72, 6, 138, 69), (78, 9, 136, 66))
    made["chain"] = label("chain", "체인", (10, 13, 198, 66), (22, 16, 186, 62), DARK, how=solid)
    made["my_turn"] = label("my_turn", "자기 턴", (20, 13, 252, 64), (30, 16, 242, 59), how=solid)
    made["opponent_turn"] = label("opponent_turn", "상대 턴", (20, 13, 252, 64), (30, 16, 242, 59), how=solid)
    made["ride"] = label("ride", "라이드", (28, 14, 180, 60), (34, 17, 176, 57), how=solid)
    made["decoration"] = label("decoration", "데코레", (22, 9, 150, 62), (28, 12, 148, 59), how=solid)
    made["recollect"] = label("recollect", "리콜렉트", (44, 8, 232, 66), (48, 14, 230, 60), DARK, how=solid)
    # 검은 외곽선 흰 글자(바탕은 세로 그라데이션)
    made["cross"] = label("cross", "크로스", (50, 14, 215, 61), (54, 15, 212, 60), stroke=5)
    made["phase_main"] = label("phase_main", "메인 페이즈", (16, 14, 270, 61), (20, 16, 266, 59), stroke=5)
    made["phase_attack"] = label("phase_attack", "어택 페이즈", (16, 14, 258, 61), (20, 16, 254, 59), stroke=5)
    made["phase_spell"] = label("phase_spell", "스펠 컷인", (16, 14, 258, 61), (20, 16, 254, 59), stroke=5)
    made["harmony"] = label("harmony", "하모니", (28, 12, 290, 63), (40, 14, 280, 61), stroke=5)
    made["accessories"] = label("accessories", "액세", (84, 18, 194, 54), (92, 19, 188, 53), stroke=4)
    made["rise_02"] = label("rise_02", "라이즈", (44, 16, 170, 57), (48, 17, 166, 56), stroke=4)
    made["team"] = team("team", "팀", (70, 0, 226, 74), (84, 3, 222, 71))
    made["dreamteam"] = team("dreamteam", "드림 팀", (70, 0, 362, 74), (76, 3, 362, 71))
    made["beat"], made["down"], made["guard"] = banner("비트"), banner("다운"), banner("가드")
    for name, lab in (("turn_01", "턴"), ("turn_02", "턴"), ("game_01", "게임"), ("game_02", "게임")):
        made[name] = counter(name, lab)
    for name, im in made.items():
        im.save(OUT / f"{name}.png")
    print(f"한국어 아이콘 {len(made)}개 -> {OUT}")


if __name__ == "__main__":
    main()
