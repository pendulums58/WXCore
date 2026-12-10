"""WXN1 기록(runner/nn.h) 읽기. 결정을 묶음 배열로 펼친다.

토큰 특징은 0이 아닌 것만 저장돼 있어서(번호 + f16 값), 묶음을 만들 때 dense로 바꾼다.
"""
import struct

import numpy as np

GAME_TAG = 0x454D4147
TOKEN_OPTION, TOKEN_STOP = 3, 4
F_PICKED = 60   # ai_tokens.h tf::kPicked
REQ_N_PICKED = 8  # 요청 토큰 x[8] = 고른 수 / 5
F_BLOCKED = 69  # 반복 막기로 가린 후보(ai_tokens.h tf::kBlocked)


class Records:
    """결정 표(dec_*)와 토큰 표(tok_*). 결정 i의 토큰은 tok_start[i] .. + T[i]"""

    def __init__(self):
        self.F = 0


def read(paths, max_games=None):
    if isinstance(paths, str):
        paths = [paths]
    r = Records()
    tok = {k: [] for k in ("type", "cid", "desc", "aux", "nnz")}
    idx_parts, val_parts = [], []
    dec = {k: [] for k in ("tok_start", "T", "C", "seat", "rtype", "lo", "hi", "pick_start", "K", "z", "value",
                           "by_nn", "stopped", "step_start", "game")}
    picks = []
    step_logp = []
    n_tok = 0
    n_games = 0
    for path in paths:
        data = open(path, "rb").read()
        if data[:4] != b"WXN1":
            raise ValueError(f"{path}: WXN1 파일이 아님")
        F, ver = struct.unpack_from("<II", data, 4)
        if ver not in (1, 2):
            raise ValueError(f"{path}: 버전 {ver}")
        if r.F and r.F != F:
            raise ValueError("파일마다 특징 수가 다름")
        r.F = F
        pos = 12
        while pos < len(data):
            if max_games is not None and n_games >= max_games:
                break
            tag, seed, winner, n_dec = struct.unpack_from("<IQBI", data, pos)
            if tag != GAME_TAG:
                raise ValueError(f"{path}: 판 머리가 깨짐(위치 {pos})")
            pos += 17
            for _ in range(n_dec):
                seat, rtype, lo, hi, T, C, K = struct.unpack_from("<BBHHHHH", data, pos)
                pos += 12
                pk = np.frombuffer(data, np.uint16, K, pos)
                pos += 2 * K
                dec["step_start"].append(len(step_logp))
                if ver == 1:
                    _, value, by_nn = struct.unpack_from("<ffB", data, pos)
                    pos += 9
                    stopped = int(K < hi and K >= lo)
                else:
                    by_nn, stopped, value, ns = struct.unpack_from("<BBfB", data, pos)
                    pos += 7
                    step_logp.extend(struct.unpack_from(f"<{ns}f", data, pos))
                    pos += 4 * ns
                tok["type"].append(np.frombuffer(data, np.uint8, T, pos)); pos += T
                tok["cid"].append(np.frombuffer(data, np.uint32, T, pos)); pos += 4 * T
                tok["desc"].append(np.frombuffer(data, np.uint32, T, pos)); pos += 4 * T
                tok["aux"].append(np.frombuffer(data, np.uint32, T, pos)); pos += 4 * T
                nnz = np.frombuffer(data, np.uint8, T, pos); pos += T
                tok["nnz"].append(nnz)
                s = int(nnz.sum())
                idx_parts.append(np.frombuffer(data, np.uint8, s, pos)); pos += s
                val_parts.append(np.frombuffer(data, np.float16, s, pos)); pos += 2 * s
                dec["tok_start"].append(n_tok)
                dec["T"].append(T)
                dec["C"].append(C)
                dec["seat"].append(seat)
                dec["rtype"].append(rtype)
                dec["lo"].append(lo)
                dec["hi"].append(hi)
                dec["pick_start"].append(len(picks))
                dec["K"].append(K)
                picks.extend(int(x) for x in pk)
                dec["z"].append(1.0 if seat == winner else -1.0)
                dec["value"].append(value)
                dec["by_nn"].append(by_nn)
                dec["stopped"].append(stopped)
                dec["game"].append(n_games)
                n_tok += T
            n_games += 1
    for k, v in tok.items():
        setattr(r, "tok_" + k, np.concatenate(v) if v else np.zeros(0))
    r.tok_idx = np.concatenate(idx_parts) if idx_parts else np.zeros(0, np.uint8)
    r.tok_val = np.concatenate(val_parts).astype(np.float32) if val_parts else np.zeros(0, np.float32)
    r.tok_fstart = np.concatenate([[0], np.cumsum(r.tok_nnz.astype(np.int64))])
    for k, v in dec.items():
        setattr(r, "dec_" + k, np.array(v))
    r.picks = np.array(picks, np.int64)
    r.step_logp = np.array(step_logp, np.float32)
    r.n_games = n_games
    return r


def steps(r, decisions, with_logp=False):
    """결정을 차례(한 장씩 고르기)로 펼친다: (결정, 지금까지 고른 수 s, 목표 후보 번호. C면 「그만」).
    with_logp면 기록된 차례별 log 확률(신경망의 답만)도 돌려준다"""
    out, lp = [], []
    for i in decisions:
        K, C = int(r.dec_K[i]), int(r.dec_C[i])
        ps = r.picks[r.dec_pick_start[i]: r.dec_pick_start[i] + K]
        n = K + int(r.dec_stopped[i])
        for s in range(K):
            out.append((i, s, int(ps[s])))
        if r.dec_stopped[i]:
            out.append((i, K, C))  # 그만
        if with_logp:
            st = int(r.dec_step_start[i])
            have = r.dec_by_nn[i] and st + n <= len(r.step_logp)
            lp.extend(r.step_logp[st: st + n] if have else [np.nan] * n)
    out = np.array(out, np.int64).reshape(-1, 3)
    return (out, np.array(lp, np.float32)) if with_logp else out


class Vocab:
    """임베딩 키 → 줄 번호(0 = 모름). min_count번 넘게 나온 값만"""

    def __init__(self, values, min_count=1):
        u, c = np.unique(values, return_counts=True)
        self.keys = np.array([int(k) for k, n in zip(u, c) if n >= min_count and k != 0], np.int64)
        self.map = {int(k): i + 1 for i, k in enumerate(self.keys)}

    def __len__(self):
        return len(self.keys)

    def lookup(self, values):
        if len(self.keys) == 0:
            return np.zeros(len(values), np.int64)
        pos = np.searchsorted(self.keys, values)
        pos = np.clip(pos, 0, len(self.keys) - 1)
        hit = self.keys[pos] == values
        return np.where(hit, pos + 1, 0)


def batch(r, items, vocabs, F):
    """(결정, s, 목표) 묶음 → 텐서 재료(numpy). 고른 후보 표시와 요청 토큰의 고른 수를 s에 맞춘다"""
    B = len(items)
    Ts = r.dec_T[items[:, 0]]
    Tm = int(Ts.max())
    f = np.zeros((B, Tm, F), np.float32)
    typ = np.zeros((B, Tm), np.int64)
    cid = np.zeros((B, Tm), np.int64)
    desc = np.zeros((B, Tm), np.int64)
    aux = np.zeros((B, Tm), np.int64)
    mask = np.zeros((B, Tm), bool)
    legal = np.zeros((B, Tm), bool)   # 고를 수 있는 후보·그만 자리
    target = np.zeros(B, np.int64)    # 목표 토큰 자리
    z = np.zeros(B, np.float32)
    for b, (i, s, tgt) in enumerate(items):
        t0, T, C = int(r.dec_tok_start[i]), int(r.dec_T[i]), int(r.dec_C[i])
        sl = slice(t0, t0 + T)
        typ[b, :T] = r.tok_type[sl]
        cid[b, :T] = vocabs["cid"].lookup(r.tok_cid[sl].astype(np.int64))
        desc[b, :T] = vocabs["desc"].lookup(r.tok_desc[sl].astype(np.int64))
        aux[b, :T] = vocabs["aux"].lookup(r.tok_aux[sl].astype(np.int64))
        mask[b, :T] = True
        fs, fe = r.tok_fstart[t0], r.tok_fstart[t0 + T]
        rows = np.repeat(np.arange(T), r.tok_nnz[sl])
        f[b, rows, r.tok_idx[fs:fe]] = r.tok_val[fs:fe]
        c0 = T - 1 - C  # 첫 후보 자리(그만은 T-1)
        ps = r.picks[r.dec_pick_start[i]: r.dec_pick_start[i] + s]
        f[b, c0 + ps, F_PICKED] = 1.0
        f[b, 1, REQ_N_PICKED] = s / 5.0
        if s < int(r.dec_hi[i]):
            legal[b, c0: c0 + C] = f[b, c0: c0 + C, F_BLOCKED] == 0
            legal[b, c0 + ps] = False
        if s >= int(r.dec_lo[i]):
            legal[b, T - 1] = True
        target[b] = c0 + tgt if tgt < C else T - 1
        z[b] = r.dec_z[i]
    rtype = r.dec_rtype[items[:, 0]].astype(np.int64)
    return dict(f=f, type=typ, cid=cid, desc=desc, aux=aux, mask=mask, legal=legal, target=target, z=z, rtype=rtype)
