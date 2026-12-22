#!/usr/bin/env python3
"""
아카이브의 공식 텍스트 아이콘 -> <출력 폴더>/icons/ (그림 + icons.json 매핑)

  python tools/copy_icons.py [아카이브 폴더] [출력 폴더]
    아카이브 폴더 기본값: D:/Claude Workspace/WixossArchive (guides/mirror의 icon_txt_*.png를 읽기만 한다)
    출력 폴더 기본값: 레포 최상단 (icons/는 git에 올리지 않는다. 카드 DB 저장소 묶음에는 넣는다)

- icons.json: {"토큰": "그림 파일"}. 프레임이 데이터 폴더마다 읽고 뒤가 덮는다(오리카 팩은 자기 icons/를 둔다)
- 공식 그림이 없는 아이콘은 tools/icons_extra/(tools/make_icons.py로 만든다)에서 복사한다
- 번역 코드(【출】《백》·[Enter] 등)는 tools/icon_codes_ko.json·icon_codes_en.json으로 같은 그림에 잇는다
- 언어판 그림(tools/icons_ko/·icons_en/, tools/make_icons_ko.py·make_icons_en.py로 만든다)은 <출력 폴더>/lang/<언어>/icons/에 같은 파일 이름으로 복사한다.
  매핑은 icons.json 하나이고, 프레임은 표시 언어의 lang/<언어>/icons/ 그림을 먼저 쓴다
- 《白×0》처럼 색 뒤에 수가 붙은 것은 프레임이 색 아이콘 + 「×0」으로 그린다. 매핑에 없는 토큰(카드 이름 인용 등)은 원문 그대로 보인다
"""
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ARCHIVE = Path(sys.argv[1] if len(sys.argv) > 1 else r"D:\Claude Workspace\WixossArchive")
OUT = (Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT) / "icons"
SRC = ARCHIVE / "guides" / "mirror" / "products" / "wixoss" / "img" / "card" / "icon"

# 토큰 -> 아카이브 그림 이름(icon_txt_<이름>.png). 색은 텍스트용 평면 아이콘(white), 보석 모양(white2)은 쓰지 않는다
ICONS = {
    "【出】": "arrival", "【自】": "auto", "【起】": "starting", "【常】": "regular",
    "【チーム】": "team", "【チーム出】": "arrival_team", "【チーム自】": "auto_team",
    "【チーム起】": "starting_team", "【チーム常】": "regular_team", "【ドリームチーム】": "dreamteam",
    "【ライフバースト】": "burst", "《ライフバースト》": "burst",
    "《白》": "white", "《赤》": "red", "《青》": "blue", "《緑》": "green", "《黒》": "black", "《無》": "null",
    "《コインアイコン》": "coin",
    "《メインフェイズアイコン》": "phase_main", "《アタックフェイズアイコン》": "phase_attack",
    "《スペルカットインアイコン》": "phase_spell",
    "《メインフェイズ》": "phase_main", "《アタックフェイズ》": "phase_attack", "《バーストアイコン》": "burst",  # 원문 변형(WXDi 일부)
    "《ターン１回》": "turn_01",
    "《クロスアイコン》": "cross", "【クロス出】": "arrival_cross", "【クロス常】": "regular_cross", "【クロス起】": "starting_cross",
    "《ライズアイコン》": "rise_02", "《レイヤーアイコン》": "layer_mark",
    "《トラップアイコン》": "trap_mark", "【トラップアイコン】": "trap_mark",
    "《ヘブン》": "heaven", "《アクセアイコン》": "accessories",
    "【ライド】": "ride", "【チェイン】": "chain", "【デコレ】": "decoration", "【ハーモニー】": "harmony",
    "《リコレクトアイコン》": "recollect", "【歌のカケラ】": "utanokakera",
    "《自分ターン》": "my_turn", "《相手ターン》": "opponent_turn",
}
# 공식 그림이 없는 것: tools/make_icons.py가 만든 tools/icons_extra/<이름>.png
EXTRA = {
    "《ターン２回》": "turn_02", "《ゲーム１回》": "game_01", "《ゲーム２回》": "game_02", "【クロス自】": "auto_cross",
    "《ダウン》": "down", "《ガードアイコン》": "guard", "《ビートアイコン》": "beat",
    # 코스트 줄 전용(카드 텍스트에는 없는 토큰). 프레임의 cost_icons가 쓴다
    "《白コスト》": "cost_white", "《赤コスト》": "cost_red", "《青コスト》": "cost_blue",
    "《緑コスト》": "cost_green", "《黒コスト》": "cost_black", "《無コスト》": "cost_null",
}
# 아카이브 미러에 없는 공식 그림: 옆 앱 WXCardMaker의 에셋 팩(공식 사이트에서 받은 것)에서 복사한다. 없으면 건너뛴다
CARDMAKER = ROOT.parent / "WXCardMaker" / "assetpack" / "icons"
CARDMAKER_ICONS = {
    # 화면 전용(카드 텍스트에는 없는 토큰). 카드 정보 패널이 가드 가진 카드 이름 뒤에 그린다(방패 안에 G)
    "《ガードマーク》": "icon_guard_mini",
    # 카드 텍스트(100곳)와 덱 에디터의 디소나 필터
    "《ディソナアイコン》": "icon_txt_dissona",
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    mapping, missing = {"_note": "토큰 -> 그림 파일(이 폴더 기준). tools/copy_icons.py로 만든다"}, []
    for token, name in ICONS.items():
        src = SRC / f"icon_txt_{name}.png"
        if not src.exists():
            missing.append(f"{token} ({src.name})")
            continue
        shutil.copyfile(src, OUT / f"{name}.png")
        mapping[token] = f"{name}.png"
    for token, name in EXTRA.items():
        src = ROOT / "tools" / "icons_extra" / f"{name}.png"
        if not src.exists():
            missing.append(f"{token} ({src.name})")
            continue
        shutil.copyfile(src, OUT / f"{name}.png")
        mapping[token] = f"{name}.png"
    for token, name in CARDMAKER_ICONS.items():
        src = CARDMAKER / f"{name}.png"
        if not src.exists():
            missing.append(f"{token} ({src})")
            continue
        shutil.copyfile(src, OUT / f"{name}.png")
        mapping[token] = f"{name}.png"
    # 번역판 텍스트의 코드(tools/icon_codes_ko.json·icon_codes_en.json)도 같은 그림. 그 언어판 그림(tools/icons_<언어>/)은 lang/<언어>/icons/에
    counts = []
    for lang in ("ko", "en"):
        for token, code in json.loads((ROOT / "tools" / f"icon_codes_{lang}.json").read_text(encoding="utf-8")).items():
            if token in mapping:
                mapping.setdefault(code, mapping[token])
        lang_out = OUT.parent / "lang" / lang / "icons"
        lang_out.mkdir(parents=True, exist_ok=True)
        pngs = sorted((ROOT / "tools" / f"icons_{lang}").glob("*.png"))
        for p in pngs:
            shutil.copyfile(p, lang_out / p.name)
        counts.append(f"{lang} 그림 {len(pngs)}개")
    (OUT / "icons.json").write_text(json.dumps(mapping, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"아이콘 {len(mapping) - 1}개 -> {OUT}, " + ", ".join(counts) + (f", 그림 없음: {missing}" if missing else ""))


if __name__ == "__main__":
    main()
