#!/usr/bin/env python3
"""
카드 DB 저장소(비공개 WXCore_CardDB)에 올리기

  python tools/push_carddb.py            올린다
  python tools/push_carddb.py --dry-run  바뀌는 파일만 보여 준다

올리는 것: wixoss.db(한국어판) · lang/ja/wixoss.db(일본어판) · lang/en/wixoss.db(영어판) · script/ · formats/ · lang/ · icons/ (그림은 그림 저장소로 따로. 설계: 데이터 폴더 「비공개 저장소·토큰」)
저장소를 임시 폴더에 받아 위 파일로 통째로 바꾸고(지운 스크립트도 지워진다) 커밋·푸시한다.
푸시는 gh 로그인으로 한다(Git Credential Manager 창이 뜨지 않게).

순서: python tools/build_db.py --decks → python tools/test_bundle.py → python tools/push_carddb.py
"""
import os
import shutil
import sqlite3
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

import lang_blocks

ROOT = Path(__file__).resolve().parent.parent
REPO = "https://github.com/pendulums58/WXCore_CardDB.git"
GIT_AUTH = ["-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential"]


def git(*args, cwd=None, capture=False):
    env = dict(os.environ, GCM_INTERACTIVE="never", GIT_TERMINAL_PROMPT="0")
    r = subprocess.run(["git", *GIT_AUTH, *args], cwd=cwd, env=env, check=True, text=True, encoding="utf-8",
                       capture_output=capture)
    return r.stdout if capture else ""


def remove_readonly(func, path, _):
    os.chmod(path, stat.S_IWRITE)  # .git/objects는 읽기 전용이라 Windows에서 그냥은 못 지운다
    func(path)


def main():
    dry = "--dry-run" in sys.argv
    db_path = ROOT / "wixoss.db"
    db = sqlite3.connect(f"file:{db_path.as_posix()}?mode=ro", uri=True)
    n_cards = db.execute("SELECT count(*) FROM cards").fetchone()[0]
    db.close()
    n_script = len(list((ROOT / "script").glob("*.lua")))
    head = git("rev-parse", "--short", "HEAD", cwd=ROOT, capture=True).strip()

    tmp = Path(tempfile.mkdtemp(prefix="wx_carddb_"))
    try:
        work = tmp / "repo"
        git("clone", "--depth", "1", "-q", REPO, str(work))
        # .git만 남기고 통째로 바꾼다
        for p in work.iterdir():
            if p.name == ".git":
                continue
            shutil.rmtree(p, onerror=remove_readonly) if p.is_dir() else p.unlink()
        shutil.copyfile(db_path, work / "wixoss.db")
        shutil.copytree(ROOT / "script", work / "script")
        shutil.copytree(ROOT / "formats", work / "formats")
        shutil.copytree(ROOT / "lflist", work / "lflist")  # 繭の部屋 목록
        lang_blocks.copy("클래스", work)  # 클래스 이름만(화면 문구는 클라이언트 zip에)
        # 언어별 DB(YGOPro식): 일본어판 lang/ja/wixoss.db(검색용 일본어 이름, 일본어 화면), 영어판 lang/en/wixoss.db
        for lang in ("ja", "en"):
            (work / "lang" / lang).mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / "lang" / lang / "wixoss.db", work / "lang" / lang / "wixoss.db")
        if (ROOT / "icons" / "icons.json").exists():
            shutil.copytree(ROOT / "icons", work / "icons")
        for icons in sorted((ROOT / "lang").glob("*/icons")):  # 언어판 아이콘 그림(tools/make_icons_ko.py·make_icons_en.py)
            shutil.copytree(icons, work / "lang" / icons.parent.name / "icons")
        git("add", "-A", cwd=work)
        changes = git("status", "--short", cwd=work, capture=True)
        if not changes.strip():
            print("바뀐 것 없음")
            return
        lines = changes.splitlines()
        print(f"바뀐 파일 {len(lines)}개")
        for line in lines[:30]:
            print("  " + line)
        if dry:
            return
        git("commit", "-q", "-m", f"카드 {n_cards}종, 스크립트 {n_script}개 (WXCore {head})", cwd=work)
        branch = git("rev-parse", "--abbrev-ref", "HEAD", cwd=work, capture=True).strip()
        if branch == "HEAD":  # 빈 저장소를 받으면 가지가 없다
            branch = "main"
            git("checkout", "-q", "-b", branch, cwd=work)
        git("push", "-q", "origin", f"HEAD:{branch}", cwd=work)
        print(f"올림: {REPO} ({branch}) 카드 {n_cards}종, 스크립트 {n_script}개")
    finally:
        shutil.rmtree(tmp, onerror=remove_readonly)


if __name__ == "__main__":
    main()
