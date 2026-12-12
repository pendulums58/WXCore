"""한국어 데이터의 공식 아이콘 코드를 한글 코드로 바꾼다(1회용, 2026-12-13 결정).

  python tools/ko_icon_codes.py

대상: tools/texts_ko.json, tools/strings.json의 ko(목록·_common), lang/ko/strings.conf. 일본어(ja)는 건드리지 않는다.
표는 tools/icon_codes_ko.json(공식 코드 → 한글 코드, 원본). 【…】·《…》 덩어리를 통째로 잡아 표에 정확히 있는 것만
바꾼다(부분 치환 금지: 【チーム出】 안의 【出】). 【エナチャージＮ】은 이미 쓰는 【에나 차지 N】으로, 일본어로 남은
키워드(【ランサー】 등)도 이미 쓰는 한국어 표기로(KEYWORDS). 다시 돌려도 결과는 같다.
"""
import json
import re
import unicodedata
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
TABLE = json.loads((TOOLS / "icon_codes_ko.json").read_text(encoding="utf-8"))
TOKEN = re.compile(r"【[^【】《》]*】|《[^《》【】]*》")  # 가장 안쪽 덩어리(【컨버트《青》】의 《青》)
ENA = re.compile(r"【エナチャ[ー―]ジ([０-９0-9]+)】")
# 일본어로 남은 키워드·섞인 한국어 표기 → 이미 제일 많이 쓰는 한국어 표기(사용자 결정 2026-12-13). 오른쪽과 같은 것은 괄호 서식만 맞춘다
KEYWORDS = {
    "Ｓランサー": "S랜서", "ランサー": "랜서", "アサシン": "어새신", "ゲート": "게이트", "ガード": "가드",
    "マジックボックス": "매직 박스", "ダブルクラッシュ": "더블 크러시", "ルリグバリア": "루리그 배리어", "チャーム": "참",
    "シグニバリア": "시그니 배리어", "シュート": "슈트", "リミットアッパー": "리미트 어퍼", "シャドウ": "섀도",
    "ウィルス": "바이러스", "アクセ": "액세", "マルチエナ": "멀티 에나", "ソウル": "소울",
    "어쌔신": "어새신", "섀도우": "섀도", "S 랜서": "S랜서", "더블 크래시": "더블 크러시", "슛": "슈트",
    "랜서": "랜서", "S랜서": "S랜서", "어새신": "어새신", "섀도": "섀도",
}
CONDS = {  # 【シャドウ（…）】 등 괄호 안에 남은 일본어 조건
    "レベル１": "레벨 1", "レベル２": "레벨 2", "シグニ": "시그니", "スペル": "스펠", "赤": "적",
    "レベル２以下": "레벨 2 이하", "レベル２以下のシグニ": "레벨 2 이하의 시그니", "レベル２のシグニ": "레벨 2의 시그니",
    "レベル３以上のシグニ": "레벨 3 이상의 시그니", "宣言された色": "선언된 색", "宣言された色のシグニ": "선언된 색의 시그니",
    "パワー3000以下のシグニ": "파워 3000 이하의 시그니", "パワー8000以下のシグニ": "파워 8000 이하의 시그니",
    "パワー10000以下のシグニ": "파워 10000 이하의 시그니", "このシグニのパワー以下のシグニ": "이 시그니의 파워 이하의 시그니",
    "このシグニの下にあるシグニと同じレベルのシグニ": "이 시그니 아래에 있는 시그니와 같은 레벨의 시그니",
}
KW = re.compile("【(" + "|".join(sorted(KEYWORDS, key=len, reverse=True)) + r")\s*(?:[（(](.*)[）)])?】")


def keyword(tok):
    m = KW.fullmatch(tok)
    if not m:
        return tok
    return f"【{KEYWORDS[m[1]]}" + (f"({CONDS.get(m[2], m[2])})" if m[2] is not None else "") + "】"
NOTE = ("구축덱 카드 한국어 초벌 번역. 키 = 대표 cid(같은 cid의 다른 인쇄본에도 적용). "
        "아이콘 코드는 한글 코드로 쓴다(【출】【자】【기】【상】《턴 1회》《녹×1》 등, 표는 tools/icon_codes_ko.json). "
        "키워드도 한국어로(【에나 차지 1】).")


def convert(s):
    s = ENA.sub(lambda m: f"【에나 차지 {unicodedata.normalize('NFKC', m[1])}】", s)
    return TOKEN.sub(lambda m: TABLE.get(m[0]) or keyword(m[0]), s)


def rewrite(path, fn):
    old = path.read_text(encoding="utf-8")
    new = fn(old)
    if new != old:
        path.write_text(new, encoding="utf-8", newline="")
    print(f"{path.relative_to(ROOT)}: {'바뀜' if new != old else '그대로'}")


def texts_ko(text):
    # 일본어가 없는 파일이라 통째로 바꾼다. _note만 새 규칙으로
    text = convert(text)
    return re.sub(r'("_note": )"(?:[^"\\]|\\.)*"', lambda m: m[1] + json.dumps(NOTE, ensure_ascii=False), text, count=1)


def strings_json(text):
    # "ko": 값의 원문 구간만 바꾼다(한 줄 목록 서식 유지)
    dec = json.JSONDecoder()
    out, pos = [], 0
    for m in re.finditer(r'"ko"\s*:\s*', text):
        if m.start() < pos:
            continue
        _, end = dec.raw_decode(text, m.end())
        out += [text[pos:m.end()], convert(text[m.end():end])]
        pos = end
    return "".join(out) + text[pos:]


def strings_conf(text):
    return convert(text).replace("《コイン×", "《코인×")  # !system 1459: 뒤에 수와 》를 붙여 쓰는 반쪽 토큰


if __name__ == "__main__":
    assert convert("【チーム出】【出】【컨버트《青》】《緑×1》【エナチャージ１】【エナチャ―ジ２】【エナチャージ12】") == \
        "【팀 출】【출】【컨버트《청》】《녹×1》【에나 차지 1】【에나 차지 2】【에나 차지 12】"
    assert convert("【Ｓランサー】【シャドウ（レベル１）】【섀도우(시그니)】【랜서 (조건)】【슛】【ガードアイコン】") == \
        "【S랜서】【섀도(레벨 1)】【섀도(시그니)】【랜서(조건)】【슈트】【ガードアイコン】"
    rewrite(TOOLS / "texts_ko.json", texts_ko)
    rewrite(TOOLS / "strings.json", strings_json)
    rewrite(ROOT / "lang" / "ko" / "strings.conf", strings_conf)
