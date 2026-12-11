"""프레임 소스(frame/*.cpp·*.h)의 한국어 문자열 리터럴을 lang/ko/strings.conf의 「!system 번호 문장」으로 옮긴다.

화면 문구는 유프로 strings.conf처럼 파일에 둔다(결정 2026-12-11). 새 문구를 소스에 "…"로 쓰고 이걸 돌리면
그 리터럴이 wxstr(번호)로 바뀌고 문장은 strings.conf의 프레임 블록 끝에 붙는다. 같은 문장은 같은 번호를 쓴다.
러너 케이스가 frame/에 한국어 리터럴이 남았는지 본다.

  python tools/frame_strings.py          옮긴다
  python tools/frame_strings.py --check  남은 리터럴만 보여 준다(파일은 그대로)

옮기지 않는 것: 주석, 원시 문자열 R"(...)", 「// wxstr 제외」가 붙은 줄(char 배열 초기값처럼 함수 호출이 안 되는 자리).
문장은 소스의 이스케이프(\\n·\\"·\\xHH)를 그대로 적는다(frame/strings.cpp가 푼다).
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONF = ROOT / "lang" / "ko" / "strings.conf"
BEGIN = "# [프레임] 화면 문구(!system)와 응답 거부 사유(!retry). tools/frame_strings.py가 새 문구를 끝에 붙인다. 문장은 고쳐도 된다"
END = "# [/프레임]"
FIRST_ID = 1000
HANGUL = re.compile("[가-힣]")
SKIP_MARK = "wxstr 제외"


def literals(src):
    """(시작, 끝, 내용) 문자열 리터럴. 주석·문자 리터럴·원시 문자열은 건너뛴다"""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            i = src.find("\n", i)
            i = n if i < 0 else i
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2)
            i = n if j < 0 else j + 2
        elif c == "'":
            j = i + 1
            while j < n and src[j] != "'":
                j += 2 if src[j] == "\\" else 1
            i = j + 1
        elif c == "R" and src.startswith('R"', i) and not (src[i - 1].isalnum() or src[i - 1] == "_"):
            m = re.match(r'R"([^(]*)\(', src[i:])
            j = src.find(")" + m.group(1) + '"', i)
            i = j + len(m.group(1)) + 2
        elif c == '"':
            j = i + 1
            while src[j] != '"':
                j += 2 if src[j] == "\\" else 1
            start = i - 2 if src[i - 2:i] == "u8" else i
            out.append((start, j + 1, src[i + 1:j]))
            i = j + 1
        else:
            i += 1
    return out


def groups(src, lits):
    """붙어 있는 리터럴("a" "b")을 하나로"""
    out = []
    for lit in lits:
        if out and src[out[-1][1]:lit[0]].strip() == "":
            s, _, text = out[-1]
            out[-1] = (s, lit[1], text + lit[2])
        else:
            out.append(lit)
    return out


def line_of(src, pos):
    a = src.rfind("\n", 0, pos) + 1
    b = src.find("\n", pos)
    return src[a:b if b >= 0 else len(src)]


def read_conf():
    raw = CONF.read_bytes().decode("utf-8")
    nl = "\r\n" if "\r\n" in raw else "\n"
    text = raw.replace("\r\n", "\n")
    if BEGIN not in text:
        text = text.rstrip("\n") + "\n\n" + BEGIN + "\n" + END + "\n"
    ids = {}
    for m in re.finditer(r"^!system (\d+) (.*)$", text, re.M):
        ids.setdefault(m.group(2), int(m.group(1)))
    return text, nl, ids


def main():
    check = "--check" in sys.argv
    text, nl, ids = read_conf()
    next_id = max(list(ids.values()) + [FIRST_ID - 1]) + 1
    added, left = [], 0
    files = sorted(list((ROOT / "frame").glob("*.cpp")) + list((ROOT / "frame").glob("*.h")))
    for path in files:
        if path.name in ("strings.cpp", "strings.h"):
            continue
        raw = path.read_bytes().decode("utf-8")
        bom = raw.startswith("﻿")
        src = raw.lstrip("﻿")
        found = [g for g in groups(src, literals(src)) if HANGUL.search(g[2]) and SKIP_MARK not in line_of(src, g[0])]
        if not found:
            continue
        left += len(found)
        if check:
            for s, _, t in found:
                print(f"{path.name}:{src.count(chr(10), 0, s) + 1}: \"{t}\"")
            continue
        for s, e, t in reversed(found):
            if t not in ids:
                ids[t] = next_id
                added.append((next_id, t))
                next_id += 1
            src = src[:s] + f"wxstr({ids[t]})" + src[e:]
        if '#include "strings.h"' not in src:
            m = list(re.finditer(r'^#include "[^"]+"\s*$', src, re.M))
            at = m[0].end() if m and path.suffix == ".cpp" and m[0].group(0).startswith(f'#include "{path.stem}.h"') else (m[-1].end() if m else 0)
            src = src[:at] + '\n#include "strings.h"' + src[at:] if m else '#include "strings.h"\n' + src
        path.write_bytes((("﻿" if bom else "") + src).encode("utf-8"))
    if check:
        print(f"남은 한국어 리터럴 {left}개")
        return 1 if left else 0
    if added:
        b, e = text.index(BEGIN), text.index(END)
        block = text[b:e].rstrip("\n") + "\n" + "".join(f"!system {i} {t}\n" for i, t in added)
        text = text[:b] + block + text[e:]
        CONF.write_bytes(text.replace("\n", nl).encode("utf-8"))
    print(f"옮김 {left}곳, 새 문장 {len(added)}개 → {CONF.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
