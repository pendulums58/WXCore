#!/usr/bin/env python3
"""
「能力が同じシグニ」 묶음 만들기 (WXK05-029)

  python tools/ability_groups.py [DB 경로]

DB 경로 기본값은 레포 최상단 lang/ja/wixoss.db(언어별 DB의 일본어판, build_db.py가 만든다). 덱 카드만 든 DB(build_db.py --decks)로 돌리면 묶음이 빠지므로 전체 DB로 돌린다
(전체 DB를 임시 폴더에 빌드: python tools/build_db.py <아카이브> <임시 폴더>).
DB의 ja 텍스트(능력·라이프 버스트·【トラップ】, 주석 （…） 제외, WXK05-029 FAQ 2)가 모두 같은 시그니를 묶어
script/utility.lua의 「-- BEGIN ability groups」~「-- END ability groups」 사이를 다시 쓴다. 능력이 없는 시그니도 한 묶음이다(FAQ 3).
코어는 카드 텍스트를 비교하지 않는다. 오리카는 이 표에 손으로 cid를 더한다(다시 돌리면 공식 카드 것만 남는다).
"""
import collections
import re
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
UTILITY = ROOT / "script" / "utility.lua"
BEGIN = "-- BEGIN ability groups"
END = "-- END ability groups"
TYPE_SIGNI = 1 << 1


def groups(db):
    texts = collections.defaultdict(list)
    for cid, kind, idx, text in db.execute("select cid, kind, idx, text from strings where lang='ja' order by cid, kind, idx"):
        texts[cid].append((kind, re.sub(r"（[^）]*）", "", text).strip()))
    out = collections.defaultdict(list)
    for cid, ty in db.execute("select cid, type from cards order by cid"):
        if ty & TYPE_SIGNI:
            out[tuple(texts.get(cid, []))].append(cid)
    return sorted((v for v in out.values() if len(v) > 1), key=lambda v: v[0])


def main():
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "lang" / "ja" / "wixoss.db"
    db = sqlite3.connect(f"file:{path.as_posix()}?mode=ro", uri=True)
    lines = [BEGIN + " (tools/ability_groups.py가 만든다)", "aux.ABILITY_GROUPS = {"]
    for g in groups(db):
        lines.append("  {" + ", ".join(map(str, g)) + "},")
    lines += ["}", END]
    src = UTILITY.read_text(encoding="utf-8")
    pat = re.compile(re.escape(BEGIN) + r".*?" + re.escape(END), re.S)
    block = "\n".join(lines)
    src = pat.sub(lambda _: block, src) if pat.search(src) else src.rstrip("\n") + "\n\n" + block + "\n"
    UTILITY.write_bytes(src.encode("utf-8"))
    print(f"{len(lines) - 4}묶음")


if __name__ == "__main__":
    main()
