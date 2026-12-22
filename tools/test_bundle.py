#!/usr/bin/env python3
"""
테스트용 카드 데이터 묶음 만들기 (내부 테스트 배포용. DB·스크립트·formats·아이콘은 비공개 WXCore_CardDB에도
올린다(tools/push_carddb.py). 그림 저장소가 생기기 전까지 그림은 이 묶음으로 준다)

  python tools/test_bundle.py

만드는 것 (레포 최상단, git에 올리지 않는다):
  carddb_test/        wixoss.db · lang/ja/wixoss.db · script/ · formats/ · lang/ · icons/ · pics/<cid>.jpg·<cid>_<idx>.jpg (DB에 든 카드의 모든 판본)
  carddb_test.zip     위 폴더를 묶은 것. 테스터는 클라이언트 폴더(batoru_path.exe 옆)에 풀면 된다

순서: python tools/build_db.py --decks → python tools/test_bundle.py (그림 복사 copy_pics.py는 여기서 먼저 돌린다)
덱을 넣을 때마다 다시 만든다(docs/progress.md 「카드 넣기」).
"""
import shutil
import sqlite3
import subprocess
import sys
import zipfile
from pathlib import Path

import lang_blocks

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "carddb_test"
ZIP = ROOT / "carddb_test.zip"


def main():
    # 판본 그림이 빠진 채 묶지 않게 먼저 복사한다(WD05~WD09의 판본 그림 160장이 빠진 적이 있다)
    subprocess.run([sys.executable, str(ROOT / "tools" / "copy_pics.py")], check=True)
    db_path = ROOT / "wixoss.db"
    db = sqlite3.connect(f"file:{db_path.as_posix()}?mode=ro", uri=True)
    prints = db.execute("SELECT cid, idx FROM prints ORDER BY cid, idx").fetchall()
    db.close()

    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / "pics").mkdir(parents=True)
    shutil.copyfile(db_path, OUT / "wixoss.db")
    shutil.copytree(ROOT / "script", OUT / "script")
    shutil.copytree(ROOT / "formats", OUT / "formats")
    shutil.copytree(ROOT / "lflist", OUT / "lflist")
    lang_blocks.copy("클래스", OUT)  # 클래스 이름만(화면 문구는 클라이언트 zip에)
    for lang in ("ja", "en"):  # 언어별 DB의 일본어판·영어판
        shutil.copyfile(ROOT / "lang" / lang / "wixoss.db", OUT / "lang" / lang / "wixoss.db")
    if (ROOT / "icons" / "icons.json").exists():
        shutil.copytree(ROOT / "icons", OUT / "icons")
    for icons in sorted((ROOT / "lang").glob("*/icons")):  # 언어판 아이콘 그림(tools/make_icons_ko.py·make_icons_en.py)
        shutil.copytree(icons, OUT / "lang" / icons.parent.name / "icons")
    missing = []
    for cid, idx in prints:
        src = ROOT / "pics" / (f"{cid}.jpg" if idx == 1 else f"{cid}_{idx}.jpg")
        if src.exists():
            shutil.copyfile(src, OUT / "pics" / src.name)
        else:
            missing.append(f"{cid}_{idx}")

    if ZIP.exists():
        ZIP.unlink()
    with zipfile.ZipFile(ZIP, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(OUT.rglob("*")):
            if f.is_file():
                z.write(f, f.relative_to(OUT).as_posix())

    n_script = len(list((OUT / "script").glob("*.lua")))
    n_cards = len({cid for cid, _ in prints})
    print(f"카드 {n_cards}종, 스크립트 {n_script}개, 그림 {len(prints) - len(missing)}장(판본 {len(prints)}장) -> {OUT.name}/, {ZIP.name}")
    if missing:
        print(f"그림 없음 {len(missing)}장(python tools/copy_pics.py): {missing[:20]}")


if __name__ == "__main__":
    main()
