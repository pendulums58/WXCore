#!/usr/bin/env python3
"""
카드 그림 저장소(비공개 WXCore_Pics)에 올리기

  python tools/push_pics.py            올린다
  python tools/push_pics.py --dry-run  바뀌는 그림 수·크기만 보여 준다

올리는 것: wixoss.db에 든 카드의 모든 판본 그림 → pics/<cid>.jpg · pics/<cid>_<idx>.jpg
클라이언트는 clone하지 않고 raw 주소로 한 장씩 받는다(config/configs.json의 urls, 설계: 데이터 폴더 「카드 그림 받기」).

그림 내용은 받지 않고(--filter=blob:none, 트리만) 임시 폴더에서 바뀐 그림만 커밋한다.
GitHub는 푸시 하나에 2GB까지라 약 400MB씩 나눠 커밋·푸시한다. 푸시는 gh 로그인으로 한다.

순서: python tools/build_db.py --decks → python tools/copy_pics.py → python tools/push_pics.py
"""
import os
import shutil
import sqlite3
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "https://github.com/pendulums58/WXCore_Pics.git"
GIT_AUTH = ["-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential"]
BATCH = 400 * 1024 * 1024


def git(*args, cwd=None, capture=False, stdin=None):
    env = dict(os.environ, GCM_INTERACTIVE="never", GIT_TERMINAL_PROMPT="0")
    r = subprocess.run(["git", *GIT_AUTH, *args], cwd=cwd, env=env, check=True, capture_output=capture, input=stdin)
    return r.stdout.decode("utf-8") if capture else ""


def remove_readonly(func, path, _):
    os.chmod(path, stat.S_IWRITE)  # .git/objects는 읽기 전용이라 Windows에서 그냥은 못 지운다
    func(path)


def main():
    dry = "--dry-run" in sys.argv
    db = sqlite3.connect(f"file:{(ROOT / 'wixoss.db').as_posix()}?mode=ro", uri=True)
    prints = db.execute("SELECT cid, idx FROM prints ORDER BY cid, idx").fetchall()
    db.close()
    names, missing = [], []
    for cid, idx in prints:
        name = f"{cid}.jpg" if idx == 1 else f"{cid}_{idx}.jpg"
        (names if (ROOT / "pics" / name).exists() else missing).append(name)

    tmp = Path(tempfile.mkdtemp(prefix="wx_pics_"))
    try:
        work = tmp / "repo"
        git("clone", "-q", "--depth", "1", "--filter=blob:none", "--no-checkout", REPO, str(work))
        empty = False
        try:
            git("rev-parse", "--verify", "-q", "HEAD", cwd=work, capture=True)
            git("reset", "-q", cwd=work)  # 색인만 HEAD에 맞춘다(그림 내용은 받지 않는다)
        except subprocess.CalledProcessError:
            empty = True
        (work / "pics").mkdir()
        for name in names:
            shutil.copyfile(ROOT / "pics" / name, work / "pics" / name)
        # 바뀐 그림(새로·다름)과 지운 그림
        out = git("status", "--porcelain", "-z", "--untracked-files=all", cwd=work, capture=True)
        changed, deleted = [], []
        for entry in out.split("\0"):
            if not entry:
                continue
            code, path = entry[:2], entry[3:]
            (deleted if "D" in code else changed).append(path)
        size = sum((work / p).stat().st_size for p in changed)
        print(f"그림 {len(names)}장(판본 {len(prints)}장), 올릴 것 {len(changed)}장 {size / 2**20:.0f}MB, 지울 것 {len(deleted)}장")
        if missing:
            print(f"로컬에 없음 {len(missing)}장(python tools/copy_pics.py): {missing[:10]}")
        if dry or (not changed and not deleted):
            return
        branch = "main"
        if empty:
            git("checkout", "-q", "-b", branch, cwd=work)
        else:
            branch = git("rev-parse", "--abbrev-ref", "HEAD", cwd=work, capture=True).strip()
        # 약 400MB씩 커밋·푸시
        batch, batch_size, n = [], 0, 0
        def flush(final=False):
            nonlocal batch, batch_size, n
            if batch:
                git("add", "--pathspec-from-file=-", "--pathspec-file-nul", cwd=work, stdin="\0".join(batch).encode("utf-8"))
            if final and deleted:
                git("add", "-A", cwd=work)
            if not git("diff", "--cached", "--name-only", cwd=work, capture=True).strip():
                return
            n += 1
            git("commit", "-q", "-m", f"그림 {len(batch)}장" + (f", 지움 {len(deleted)}장" if final and deleted else ""), cwd=work)
            git("push", "-q", "origin", f"HEAD:{branch}", cwd=work)
            print(f"  푸시 {n}: {len(batch)}장 {batch_size / 2**20:.0f}MB")
            batch, batch_size = [], 0
        for p in changed:
            batch.append(p)
            batch_size += (work / p).stat().st_size
            if batch_size >= BATCH:
                flush()
        flush(final=True)
        print(f"올림: {REPO} ({branch})")
    finally:
        shutil.rmtree(tmp, onerror=remove_readonly)


if __name__ == "__main__":
    main()
