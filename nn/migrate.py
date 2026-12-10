"""입력이 늘어난 뒤 예전 모델을 옮긴다(이어서 배우기용). 예전에 하던 판단은 그대로 두고 새 입력만 0에서 시작한다.
  - 토큰 종류가 늘었으면 emb_type에 줄을 더한다(0)
  - 새 특징 칸(--zero-features)의 입력 가중치를 0으로(예전에는 늘 0이던 칸이라 무작위 초기값이 남아 있다)
  - --decks의 카드를 cid 어휘에 더한다. 새 줄은 「모름」 줄(0번)을 복사해 처음에는 예전처럼 보인다

    nn/.venv/Scripts/python nn/migrate.py ai/data/policy.pt nn/runs/ppo2/init.pt --zero-features 70 71 --decks 리와트
"""
import argparse
import json
import os
import sys

import numpy as np
import torch

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wxnn import data as D  # noqa: E402
from wxnn.model import N_TYPES, Net  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def deck_cids(name):
    d = json.load(open(os.path.join(ROOT, "decks", name + ".json"), encoding="utf-8"))
    return [int(e[0]) for e in d.get("lrig", []) + d.get("main", [])]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--zero-features", type=int, nargs="*", default=[])
    ap.add_argument("--decks", nargs="*", default=[])
    a = ap.parse_args()
    ck = torch.load(a.src, map_location="cpu", weights_only=False)
    st = ck["state"]
    c = ck["cfg"]
    old_cid = np.asarray(ck["vocabs"]["cid"], np.int64)
    add = sorted({x for n in a.decks for x in deck_cids(n)} - set(int(k) for k in old_cid))
    keys = np.array(sorted(set(int(k) for k in old_cid) | set(add)), np.int64)
    vocabs = {k: D.Vocab(np.asarray(v, np.int64)) for k, v in ck["vocabs"].items()}
    vocabs["cid"] = D.Vocab(keys)
    net = Net(c["F"], c["d"], c["layers"], c["heads"], c["ff"], c["hh"], vocabs)
    new = net.state_dict()
    for k, v in st.items():
        if k == "emb_type.weight" and v.shape[0] < N_TYPES:
            w = torch.zeros(N_TYPES, v.shape[1])
            w[: v.shape[0]] = v
            v = w
        elif k == "emb_cid.weight":
            w = v[0].repeat(len(keys) + 1, 1).clone()  # 새 카드는 「모름」으로 시작
            w[0] = v[0]
            row = {int(x): i + 1 for i, x in enumerate(old_cid)}
            for i, x in enumerate(keys):
                if int(x) in row:
                    w[i + 1] = v[row[int(x)]]
            v = w
        new[k] = v.clone()
    for j in a.zero_features:
        new["inp.weight"][:, j] = 0
    net.load_state_dict(new)
    torch.save({"state": net.state_dict(), "cfg": net.cfg, "vocabs": {k: v.keys for k, v in net.vocabs.items()}}, a.dst)
    print(f"{a.src} → {a.dst}: 토큰 종류 {N_TYPES}, cid 어휘 {len(old_cid)} → {len(keys)}(+{len(add)}), 0으로 한 특징 {a.zero_features}")


if __name__ == "__main__":
    main()
