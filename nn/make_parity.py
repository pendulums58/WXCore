"""C++ 순전파 확인 재료(runner/cases/nn/parity.*): 작은 무작위 모델 + 정해진 식의 토큰 + PyTorch 출력.
케이스(ai_cases.cpp 「신경망 순전파」)가 같은 식으로 토큰을 만들어 C++ 출력과 견준다. 모델 구조를 바꾸면 다시 만든다.

    nn/.venv/Scripts/python nn/make_parity.py
"""
import math
import os

import numpy as np
import torch

from wxnn.model import Net

F = 72
TYPES = [0, 1, 2, 2, 2, 2, 2, 5, 3, 3, 3, 3, 4]


class FixedVocab:
    def __init__(self, keys):
        self.keys = np.array(sorted(keys), np.int64)

    def __len__(self):
        return len(self.keys)

    def lookup(self, values):
        m = {int(k): i + 1 for i, k in enumerate(self.keys)}
        return np.array([m.get(int(v), 0) for v in values], np.int64)


def tokens():
    T = len(TYPES)
    f = np.zeros((T, F), np.float32)
    for t in range(T):
        for k in range(F):
            if (t + k) % 3:
                f[t, k] = math.sin(0.37 * t + 0.11 * k)
    cid = np.array([100 + 7 * t for t in range(T)], np.int64)
    desc = np.array([3 * t for t in range(T)], np.int64)
    aux = np.array([t % 4 for t in range(T)], np.int64)
    return np.array(TYPES, np.int64), cid, desc, aux, f


def main():
    torch.manual_seed(7)
    vocabs = {"cid": FixedVocab([100, 114, 128, 142, 5000]), "desc": FixedVocab([3, 9, 27, 999]), "aux": FixedVocab([1, 2])}
    net = Net(F, d=32, layers=2, heads=4, ff=64, hh=32, vocabs=vocabs)
    with torch.no_grad():  # 기본 초기값은 출력이 거의 같아서 차이가 안 보인다
        for e in (net.emb_type, net.emb_cid, net.emb_desc, net.emb_aux):
            e.weight.normal_(0, 0.5)
    typ, cid, desc, aux, f = tokens()
    T = len(typ)
    with torch.no_grad():
        logits, value = net(torch.tensor(f)[None], torch.tensor(typ)[None], torch.tensor(vocabs["cid"].lookup(cid))[None],
                            torch.tensor(vocabs["desc"].lookup(desc))[None], torch.tensor(vocabs["aux"].lookup(aux))[None],
                            torch.ones(1, T, dtype=torch.bool))
    sel = [t for t in range(T) if typ[t] in (3, 4)]
    out_dir = os.path.join(os.path.dirname(__file__), "..", "runner", "cases", "nn")
    os.makedirs(out_dir, exist_ok=True)
    net.export(os.path.join(out_dir, "parity.wxn"))
    with open(os.path.join(out_dir, "parity.txt"), "w", newline="\n") as o:
        o.write(f"{T}\n{value.item():.7f}\n" + " ".join(f"{logits[0, t].item():.7f}" for t in sel) + "\n")
    print("value", value.item(), "logits", [round(logits[0, t].item(), 5) for t in sel])


if __name__ == "__main__":
    main()
