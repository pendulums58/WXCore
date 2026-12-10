"""신경망 정책(ai-design 3-7). C++ 순전파(ai/src/ai_nn.cpp)와 구조가 같아야 한다(바꾸면 둘 다).

토큰 임베딩(수치 특징 선형 + 종류·cid·desc·aux 임베딩) → pre-LN 트랜스포머 L층 → 마지막 LayerNorm
→ 후보·그만 토큰마다 점수(pol1 → ReLU → pol2), 평균 풀링 → 가치(val1 → ReLU → val2 → tanh)
"""
import math
import struct

import numpy as np
import torch
import torch.nn as nn
import torch.nn.functional as Fn

N_TYPES = 6  # 판·요청·카드·후보·그만·남은 덱(wx_ai.h WXAI_TOKEN_*)


class Layer(nn.Module):
    def __init__(self, d, heads, ff):
        super().__init__()
        self.heads = heads
        self.ln1 = nn.LayerNorm(d)
        self.qkv = nn.Linear(d, 3 * d)
        self.proj = nn.Linear(d, d)
        self.ln2 = nn.LayerNorm(d)
        self.ff1 = nn.Linear(d, ff)
        self.ff2 = nn.Linear(ff, d)

    def forward(self, h, key_mask):
        B, T, d = h.shape
        H = self.heads
        q, k, v = self.qkv(self.ln1(h)).view(B, T, 3, H, d // H).permute(2, 0, 3, 1, 4)
        o = Fn.scaled_dot_product_attention(q, k, v, attn_mask=key_mask[:, None, None, :])
        h = h + self.proj(o.transpose(1, 2).reshape(B, T, d))
        return h + self.ff2(torch.relu(self.ff1(self.ln2(h))))


class Net(nn.Module):
    def __init__(self, F, d=64, layers=3, heads=4, ff=128, hh=64, vocabs=None):
        super().__init__()
        self.cfg = dict(F=F, d=d, layers=layers, heads=heads, ff=ff, hh=hh)
        self.vocabs = vocabs
        n = {k: len(vocabs[k]) + 1 for k in ("cid", "desc", "aux")}
        self.inp = nn.Linear(F, d)
        self.emb_type = nn.Embedding(N_TYPES, d)
        self.emb_cid = nn.Embedding(n["cid"], d)
        self.emb_desc = nn.Embedding(n["desc"], d)
        self.emb_aux = nn.Embedding(n["aux"], d)
        for e in (self.emb_type, self.emb_cid, self.emb_desc, self.emb_aux):
            nn.init.normal_(e.weight, std=0.02)
        self.layers = nn.ModuleList(Layer(d, heads, ff) for _ in range(layers))
        self.ln_f = nn.LayerNorm(d)
        self.pol1 = nn.Linear(d, hh)
        self.pol2 = nn.Linear(hh, 1)
        self.val1 = nn.Linear(d, hh)
        self.val2 = nn.Linear(hh, 1)

    def forward(self, f, typ, cid, desc, aux, mask):
        h = self.inp(f) + self.emb_type(typ) + self.emb_cid(cid) + self.emb_desc(desc) + self.emb_aux(aux)
        for layer in self.layers:
            h = layer(h, mask)
        a = self.ln_f(h)
        logits = self.pol2(torch.relu(self.pol1(a))).squeeze(-1)
        m = mask.unsqueeze(-1).float()
        pooled = (a * m).sum(1) / m.sum(1)
        value = torch.tanh(self.val2(torch.relu(self.val1(pooled))).squeeze(-1))
        return logits, value

    # .wxn 내보내기(ai_nn.cpp Net::load가 읽는 형식)
    def export(self, path):
        ts = []

        def f32(name, t):
            ts.append((name, 0, np.ascontiguousarray(t.detach().cpu().numpy(), np.float32)))

        def i32(name, a):
            ts.append((name, 1, np.ascontiguousarray(np.asarray(a), np.int32)))

        c = self.cfg
        i32("config", [c["F"], c["d"], c["layers"], c["heads"], c["ff"], c["hh"]])
        for k in ("cid", "desc", "aux"):
            i32("vocab_" + k, self.vocabs[k].keys)
            f32("emb_" + k, getattr(self, "emb_" + k).weight)
        f32("emb_type", self.emb_type.weight)

        def lin(name, l):
            f32(name + ".w", l.weight)
            f32(name + ".b", l.bias)

        lin("in", self.inp)
        for i, L in enumerate(self.layers):
            p = f"l{i}."
            lin(p + "ln1", L.ln1)
            lin(p + "ln2", L.ln2)
            lin(p + "qkv", L.qkv)
            lin(p + "proj", L.proj)
            lin(p + "ff1", L.ff1)
            lin(p + "ff2", L.ff2)
        lin("ln_f", self.ln_f)
        lin("pol1", self.pol1)
        lin("pol2", self.pol2)
        lin("val1", self.val1)
        lin("val2", self.val2)
        with open(path, "wb") as out:
            out.write(b"WXNN" + struct.pack("<II", 1, len(ts)))
            for name, dtype, a in ts:
                nb = name.encode()
                out.write(struct.pack("<H", len(nb)) + nb + struct.pack("<BB", dtype, a.ndim))
                out.write(struct.pack(f"<{a.ndim}I", *a.shape))
                out.write(a.tobytes())
