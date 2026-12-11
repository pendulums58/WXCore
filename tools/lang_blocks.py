"""lang/<언어>/strings.conf를 블록 하나만 남겨 다른 폴더로 복사한다.

개발 폴더의 strings.conf에는 두 블록이 함께 있다: 「# [클래스]」(build_db.py, 카드 DB 저장소에 올린다)와
「# [프레임]」(화면 문구·거부 사유, 클라이언트 zip에 넣는다). 클라이언트 폴더가 저장소보다 먼저 읽혀서, 섞어 두면
클라이언트에 든 예전 클래스 이름이 저장소의 새 이름을 가린다. 그래서 따로 나눠 넣는다.

  python tools/lang_blocks.py 클래스 <대상 폴더>   → <대상>/lang/<언어>/strings.conf
  python tools/lang_blocks.py 프레임 <대상 폴더>
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BLOCKS = ("클래스", "프레임")


def keep_block(text, keep):
    """머리 주석과 keep 블록만 남긴다(다른 블록은 표시 줄째로 뺀다)"""
    for name in BLOCKS:
        if name != keep:
            text = re.sub(rf"\n?# \[{name}\][^\n]*\n.*?# \[/{name}\]\n?", "\n", text, flags=re.S)
    return re.sub(r"\n{3,}", "\n\n", text)


def copy(keep, dest):
    n = 0
    for src in sorted((ROOT / "lang").glob("*/strings.conf")):
        raw = src.read_bytes().decode("utf-8")
        nl = "\r\n" if "\r\n" in raw else "\n"
        text = keep_block(raw.replace("\r\n", "\n"), keep)
        if f"# [{keep}]" not in text:
            continue  # 이 언어에는 그 블록이 없다(프레임 문구는 ko만)
        out = Path(dest) / "lang" / src.parent.name / "strings.conf"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(text.replace("\n", nl).encode("utf-8"))
        n += 1
    return n


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in BLOCKS:
        sys.exit(__doc__)
    print(f"lang/: {sys.argv[1]} 블록 {copy(sys.argv[1], sys.argv[2])}개 언어 → {sys.argv[2]}")
