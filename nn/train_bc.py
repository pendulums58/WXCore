"""N2 증류(행동 복제, ai-design 3-7): 지금 AI의 셀프 플레이 기록(wx_runner --nn-record)으로
정책은 지금 AI의 선택을, 가치는 최종 승패를 배운다. 결과는 .wxn(러너·프레임이 읽는다)과 .pt(이어 학습).

    nn/.venv/Scripts/python nn/train_bc.py ai/data/samples/bc.wxn1 --out ai/data/policy.wxn
"""
import argparse
import json
import math
import os
import time

import numpy as np
import torch
import torch.nn.functional as Fn

from wxnn import data as D
from wxnn.model import Net


def to_torch(b, dev):
    return {k: torch.from_numpy(v).to(dev, non_blocking=True) for k, v in b.items()}


def batches(r, items, vocabs, F, bs, shuffle, rng):
    """비슷한 길이끼리 묶어 패딩을 줄인다"""
    order = rng.permutation(len(items)) if shuffle else np.arange(len(items))
    chunk = bs * 50
    out = []
    for c in range(0, len(order), chunk):
        part = order[c: c + chunk]
        part = part[np.argsort(r.dec_T[items[part, 0]], kind="stable")]
        out.extend(part[i: i + bs] for i in range(0, len(part), bs))
    if shuffle:
        rng.shuffle(out)
    for idx in out:
        yield D.batch(r, items[idx], vocabs, F)


def run_epoch(net, r, items, vocabs, F, bs, dev, opt=None, sched=None, rng=None, value_w=0.5):
    train = opt is not None
    net.train(train)
    tot = dict(n=0, loss=0.0, hit=0, vmse=0.0, vsign=0, act_n=0, act_hit=0, card_n=0, card_hit=0)
    torch.set_grad_enabled(train)
    for nb in batches(r, items, vocabs, F, bs, train, rng):
        b = to_torch(nb, dev)
        logits, value = net(b["f"], b["type"], b["cid"], b["desc"], b["aux"], b["mask"])
        logits = logits.masked_fill(~b["legal"], -1e9)
        pl = Fn.cross_entropy(logits, b["target"])
        vl = Fn.mse_loss(value, b["z"])
        loss = pl + value_w * vl
        if train:
            opt.zero_grad(set_to_none=True)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(net.parameters(), 1.0)
            opt.step()
            sched.step()
        B = len(nb["z"])
        hit = (logits.argmax(1) == b["target"]).cpu().numpy()
        tot["n"] += B
        tot["loss"] += pl.item() * B
        tot["hit"] += int(hit.sum())
        tot["vmse"] += vl.item() * B
        tot["vsign"] += int(((value > 0) == (b["z"] > 0)).sum().item())
        rt = nb["rtype"]
        tot["act_n"] += int((rt == 3).sum())
        tot["act_hit"] += int(hit[rt == 3].sum())
        tot["card_n"] += int((rt == 1).sum())
        tot["card_hit"] += int(hit[rt == 1].sum())
    n = max(1, tot["n"])
    return dict(loss=tot["loss"] / n, acc=tot["hit"] / n, vmse=tot["vmse"] / n, vacc=tot["vsign"] / n,
                act_acc=tot["act_hit"] / max(1, tot["act_n"]), card_acc=tot["card_hit"] / max(1, tot["card_n"]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("data", nargs="+")
    ap.add_argument("--out", required=True, help=".wxn(같은 이름의 .pt·.md도 쓴다)")
    ap.add_argument("--max-games", type=int)
    ap.add_argument("--holdout", type=float, default=0.05)
    ap.add_argument("--epochs", type=int, default=3)
    ap.add_argument("--bs", type=int, default=512)
    ap.add_argument("--lr", type=float, default=1e-3)
    ap.add_argument("--d", type=int, default=64)
    ap.add_argument("--layers", type=int, default=3)
    ap.add_argument("--heads", type=int, default=4)
    ap.add_argument("--ff", type=int, default=128)
    ap.add_argument("--min-count", type=int, default=20, help="cid·desc 임베딩을 둘 최소 등장 수")
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args()
    dev = "cuda" if torch.cuda.is_available() else "cpu"
    torch.manual_seed(a.seed)
    rng = np.random.default_rng(a.seed)
    t0 = time.time()
    r = D.read(a.data, a.max_games)
    print(f"기록 {r.n_games}판, 결정 {len(r.dec_T)}개, 토큰 {len(r.tok_type)}개 ({time.time() - t0:.0f}초)", flush=True)
    hold_games = rng.random(r.n_games) < a.holdout
    is_hold = hold_games[r.dec_game]
    train_dec = np.nonzero(~is_hold)[0]
    hold_dec = np.nonzero(is_hold)[0]
    tr_tok = np.concatenate([np.arange(r.dec_tok_start[i], r.dec_tok_start[i] + r.dec_T[i]) for i in train_dec[::7]])
    vocabs = {"cid": D.Vocab(r.tok_cid[tr_tok].astype(np.int64), max(1, a.min_count // 7)),
              "desc": D.Vocab(r.tok_desc[tr_tok].astype(np.int64), max(1, a.min_count // 7)),
              "aux": D.Vocab(r.tok_aux[tr_tok].astype(np.int64), 2)}
    tr = D.steps(r, train_dec)
    ho = D.steps(r, hold_dec)
    print(f"차례 학습 {len(tr)}개 / 검증 {len(ho)}개, 임베딩 cid {len(vocabs['cid'])} desc {len(vocabs['desc'])} aux {len(vocabs['aux'])}",
          flush=True)
    net = Net(r.F, a.d, a.layers, a.heads, a.ff, a.d, vocabs).to(dev)
    opt = torch.optim.AdamW(net.parameters(), lr=a.lr, weight_decay=0.01)
    total = a.epochs * math.ceil(len(tr) / a.bs)
    sched = torch.optim.lr_scheduler.OneCycleLR(opt, max_lr=a.lr, total_steps=total, pct_start=0.05)
    log = []
    base = run_epoch(net, r, ho, vocabs, r.F, a.bs, dev)
    print(f"학습 전 검증: 일치 {base['acc']:.3f}", flush=True)
    for ep in range(a.epochs):
        t1 = time.time()
        st = run_epoch(net, r, tr, vocabs, r.F, a.bs, dev, opt, sched, rng)
        ev = run_epoch(net, r, ho, vocabs, r.F, a.bs, dev)
        log.append(dict(epoch=ep + 1, train=st, hold=ev, sec=time.time() - t1))
        print(f"{ep + 1}세대 {time.time() - t1:.0f}초: 학습 손실 {st['loss']:.3f} 일치 {st['acc']:.3f} | 검증 손실 {ev['loss']:.3f} "
              f"일치 {ev['acc']:.3f}(행동 {ev['act_acc']:.3f}, 카드 {ev['card_acc']:.3f}) 가치 오차 {ev['vmse']:.3f} 승패 맞힘 {ev['vacc']:.3f}",
              flush=True)
    net.export(a.out)
    stem = os.path.splitext(a.out)[0]
    torch.save({"state": net.state_dict(), "cfg": net.cfg, "vocabs": {k: v.keys for k, v in vocabs.items()}}, stem + ".pt")
    with open(stem + ".md", "w", encoding="utf-8", newline="\n") as o:
        o.write("# 신경망 증류(N2)\n\n")
        o.write(f"- 기록 {', '.join(os.path.basename(p) for p in a.data)}: {r.n_games}판, 결정 {len(r.dec_T)}개, 차례 학습 {len(tr)} / 검증 {len(ho)}\n")
        o.write(f"- 모델: 폭 {a.d}, {a.layers}층, 헤드 {a.heads}, FF {a.ff}, 임베딩 cid {len(vocabs['cid'])} desc {len(vocabs['desc'])} aux {len(vocabs['aux'])}\n")
        o.write(f"- 학습: {a.epochs}세대, 묶음 {a.bs}, 학습률 {a.lr}\n\n")
        o.write("| 세대 | 학습 일치 | 검증 일치 | 행동 고르기 | 카드 고르기 | 가치 오차 | 승패 맞힘 |\n| --- | --- | --- | --- | --- | --- | --- |\n")
        o.write(f"| 학습 전 | | {base['acc']:.3f} | {base['act_acc']:.3f} | {base['card_acc']:.3f} | {base['vmse']:.3f} | {base['vacc']:.3f} |\n")
        for e in log:
            h = e["hold"]
            o.write(f"| {e['epoch']} | {e['train']['acc']:.3f} | {h['acc']:.3f} | {h['act_acc']:.3f} | {h['card_acc']:.3f} | {h['vmse']:.3f} | {h['vacc']:.3f} |\n")
    print("→", a.out)


if __name__ == "__main__":
    main()
