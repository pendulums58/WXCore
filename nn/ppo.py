"""N3 강화학습(PPO 셀프 플레이, ai-design 3-7). 세대마다
  1) 러너가 지금 정책(온도 1)으로 리그 대전을 두며 배우는 자리의 결정을 기록(wx_runner --nn-record --policy … --league …)
  2) PPO로 갱신(보상은 끝의 승 +1 / 패 −1, GAE), 증류 정책(기준)에서 너무 멀어지지 않게 KL 벌점
  3) 내보내고(.wxn) 몇 세대마다 지금 AI 상대 A/B(온도 0)
를 되풀이한다. 멈췄다가 같은 명령으로 이어 한다(run 폴더의 state.json).

    nn/.venv/Scripts/python nn/ppo.py --run nn/runs/ppo1 --init ai/data/policy.pt --gens 20
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time

import numpy as np
import torch
import torch.nn.functional as Fn

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wxnn import data as D  # noqa: E402
from wxnn.model import Net  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def load_pt(path, dev):
    ck = torch.load(path, map_location=dev, weights_only=False)
    vocabs = {k: D.Vocab(np.asarray(v, np.int64)) for k, v in ck["vocabs"].items()}
    c = ck["cfg"]
    net = Net(c["F"], c["d"], c["layers"], c["heads"], c["ff"], c["hh"], vocabs).to(dev)
    net.load_state_dict(ck["state"])
    return net, ck


def save_pt(net, path, extra=None):
    ck = {"state": net.state_dict(), "cfg": net.cfg, "vocabs": {k: v.keys for k, v in net.vocabs.items()}}
    ck.update(extra or {})
    torch.save(ck, path)


def advantages(r, dec, gamma, lam):
    """배우는 자리(판·자리)마다 결정 순서대로 GAE. 보상은 끝에만(z)"""
    adv = np.zeros(len(dec), np.float32)
    ret = np.zeros(len(dec), np.float32)
    key = r.dec_game[dec].astype(np.int64) * 2 + r.dec_seat[dec]
    order = np.argsort(key, kind="stable")  # 같은 판·자리 안에서는 기록 순서 = 결정 순서
    cuts = np.nonzero(np.diff(key[order]))[0] + 1
    for pos in np.split(order, cuts):
        if len(pos) == 0:
            continue
        v = r.dec_value[dec[pos]].astype(np.float32)
        z = float(r.dec_z[dec[pos[-1]]])
        nxt = np.append(v[1:], z)
        delta = gamma * nxt - v
        delta[-1] = z - v[-1]
        a = 0.0
        for t in range(len(pos) - 1, -1, -1):
            a = delta[t] + gamma * lam * a
            adv[pos[t]] = a
        ret[pos] = adv[pos] + v
    return adv, ret


def ppo_update(net, ref, r, a, dev, log):
    dec = np.nonzero(r.dec_by_nn == 1)[0]
    adv_d, ret_d = advantages(r, dec, a.gamma, a.lam)
    where = np.full(len(r.dec_T), -1, np.int64)
    where[dec] = np.arange(len(dec))
    items, old_lp = D.steps(r, dec, with_logp=True)
    ok = ~np.isnan(old_lp)
    items, old_lp = items[ok], old_lp[ok]
    adv = adv_d[where[items[:, 0]]]
    ret = ret_d[where[items[:, 0]]]
    adv = (adv - adv.mean()) / (adv.std() + 1e-8)
    opt = torch.optim.AdamW(net.parameters(), lr=a.lr, weight_decay=0.0)
    rng = np.random.default_rng(a.seed)
    st = dict(n=0, pl=0.0, vl=0.0, ent=0.0, kl_ref=0.0, kl_old=0.0, clip=0.0)
    for ep in range(a.epochs):
        net.train()
        order = rng.permutation(len(items))
        chunk = a.bs * 50
        groups = []
        for c in range(0, len(order), chunk):
            part = order[c: c + chunk]
            part = part[np.argsort(r.dec_T[items[part, 0]], kind="stable")]
            groups.extend(part[i: i + a.bs] for i in range(0, len(part), a.bs))
        rng.shuffle(groups)
        for idx in groups:
            nb = D.batch(r, items[idx], net.vocabs, r.F)
            b = {k: torch.from_numpy(v).to(dev, non_blocking=True) for k, v in nb.items()}
            logits, value = net(b["f"], b["type"], b["cid"], b["desc"], b["aux"], b["mask"])
            logits = logits.masked_fill(~b["legal"], -1e9)
            logp = Fn.log_softmax(logits, 1)
            new_lp = logp.gather(1, b["target"][:, None]).squeeze(1)
            olp = torch.from_numpy(old_lp[idx]).to(dev)
            A = torch.from_numpy(adv[idx]).to(dev)
            R = torch.from_numpy(ret[idx]).to(dev)
            ratio = torch.exp(new_lp - olp)
            surr = torch.minimum(ratio * A, ratio.clamp(1 - a.clip, 1 + a.clip) * A)
            pl = -surr.mean()
            vl = Fn.mse_loss(value, R)
            p = logp.exp()
            ent = -(p * logp.masked_fill(~b["legal"], 0)).sum(1).mean()
            with torch.no_grad():
                rl, _ = ref(b["f"], b["type"], b["cid"], b["desc"], b["aux"], b["mask"])
                rlogp = Fn.log_softmax(rl.masked_fill(~b["legal"], -1e9), 1)
            kl_ref = (p * (logp - rlogp).masked_fill(~b["legal"], 0)).sum(1).mean()
            loss = pl + a.vcoef * vl - a.ent * ent + a.beta * kl_ref
            opt.zero_grad(set_to_none=True)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(net.parameters(), 0.5)
            opt.step()
            B = len(idx)
            st["n"] += B
            st["pl"] += pl.item() * B
            st["vl"] += vl.item() * B
            st["ent"] += ent.item() * B
            st["kl_ref"] += kl_ref.item() * B
            st["kl_old"] += (olp - new_lp).mean().item() * B
            st["clip"] += ((ratio - 1).abs() > a.clip).float().mean().item() * B
    n = max(1, st.pop("n"))
    out = {k: v / n for k, v in st.items()}
    out.update(decisions=int(len(dec)), steps=int(len(items)))
    return out


def runner(a, args):
    p = subprocess.run([a.exe] + args, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return p.stdout + p.stderr


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run", required=True)
    ap.add_argument("--init", default=os.path.join(ROOT, "ai", "data", "policy.pt"))
    ap.add_argument("--gens", type=int, default=20)
    ap.add_argument("--games", type=int, default=2000)
    ap.add_argument("--threads", type=int, default=10)
    ap.add_argument("--rule-frac", type=float, default=0.3)
    ap.add_argument("--snap-frac", type=float, default=0.2)
    ap.add_argument("--snap-every", type=int, default=5)
    ap.add_argument("--eval-every", type=int, default=5)
    ap.add_argument("--eval-games", type=int, default=1000)
    ap.add_argument("--lr", type=float, default=1e-4)
    ap.add_argument("--epochs", type=int, default=2)
    ap.add_argument("--bs", type=int, default=512)
    ap.add_argument("--clip", type=float, default=0.2)
    ap.add_argument("--gamma", type=float, default=1.0)
    ap.add_argument("--lam", type=float, default=0.95)
    ap.add_argument("--vcoef", type=float, default=0.5)
    ap.add_argument("--ent", type=float, default=0.01)
    ap.add_argument("--beta", type=float, default=0.05, help="증류 정책과의 KL 벌점")
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--deck-list", help="기록 덱 목록 파일(한 줄에 덱 이름). 없으면 AI_* 덱")
    a = ap.parse_args()
    dev = "cuda" if torch.cuda.is_available() else "cpu"
    os.makedirs(a.run, exist_ok=True)
    a.run = os.path.abspath(a.run)
    # 러너는 run 폴더에 복사해 쓴다(돌리는 중에 다시 빌드해도 흔들리지 않게)
    a.exe = os.path.join(a.run, "bin", "wx_runner.exe")
    if not os.path.exists(a.exe):
        src = os.path.join(ROOT, "build", "msvc", "runner", "Release")
        shutil.copytree(src, os.path.join(a.run, "bin"), ignore=shutil.ignore_patterns("*.pdb", "*.ilk"), dirs_exist_ok=True)
    state_path = os.path.join(a.run, "state.json")
    state = json.load(open(state_path)) if os.path.exists(state_path) else {"gen": 0, "snaps": [], "log": []}
    cur_pt = os.path.join(a.run, "cur.pt")
    if not os.path.exists(cur_pt):
        shutil.copy(a.init, cur_pt)
        shutil.copy(a.init, os.path.join(a.run, "ref.pt"))
    net, _ = load_pt(cur_pt, dev)
    ref, _ = load_pt(os.path.join(a.run, "ref.pt"), dev)
    ref.eval()
    for p in ref.parameters():
        p.requires_grad_(False)
    cur_wxn = os.path.join(a.run, "cur.wxn")
    net.export(cur_wxn)
    while state["gen"] < a.gens:
        g = state["gen"] + 1
        t0 = time.time()
        rec = os.path.join(a.run, "gen.wxn1")
        for x in (rec, rec + ".games"):
            if os.path.exists(x):
                os.remove(x)
        league = os.path.join(a.run, "league.txt")
        with open(league, "w", encoding="utf-8") as o:
            o.write("".join(s + "\n" for s in state["snaps"]))
        out = runner(a, ["--nn-record", str(a.games), "--policy", cur_wxn, "--policy-temp", "1", "--league", league,
                         "--rule-frac", str(a.rule_frac), "--snap-frac", str(a.snap_frac if state["snaps"] else 0),
                         "--seed", str(a.seed * 100000 + g), "--out", rec, "--threads", str(a.threads)] +
                     (["--deck-list", os.path.abspath(a.deck_list)] if a.deck_list else []))
        m = re.search(r"대 지금 AI (\d+)판 중 (\d+)승", out)
        if not os.path.exists(rec):
            print(out)
            raise SystemExit("기록 실패")
        t1 = time.time()
        r = D.read(rec)
        st = ppo_update(net, ref, r, a, dev, None)
        del r
        os.remove(rec)
        net.export(cur_wxn)
        save_pt(net, cur_pt)
        entry = dict(gen=g, record_sec=round(t1 - t0), train_sec=round(time.time() - t1), **{k: round(v, 4) for k, v in st.items()})
        if m:
            entry["vs_rule_t1"] = f"{m.group(2)}/{m.group(1)}"
        if g % a.snap_every == 0:
            snap = os.path.join(a.run, f"gen_{g:03d}.wxn")
            shutil.copy(cur_wxn, snap)
            state["snaps"] = (state["snaps"] + [snap])[-5:]
        if g % a.eval_every == 0:
            ev = runner(a, ["--ai", str(a.eval_games), str(900000 + g * 1000), "--vs-ai", "--pool", "AI_", "--policy-ab", cur_wxn,
                            "--threads", str(a.threads)])
            m2 = re.search(r"(\d+)승\(([\d.]+)%\)", ev)
            entry["eval"] = f"{m2.group(1)}/{a.eval_games} ({m2.group(2)}%)" if m2 else ev.strip()[-200:]
        state["gen"] = g
        state["log"].append(entry)
        json.dump(state, open(state_path, "w"), ensure_ascii=False, indent=1)
        print(json.dumps(entry, ensure_ascii=False), flush=True)
        with open(os.path.join(a.run, "log.md"), "w", encoding="utf-8", newline="\n") as o:
            o.write("# PPO 셀프 플레이(N3)\n\n| 세대 | 기록 초 | 학습 초 | 대 지금 AI(온도 1) | A/B(온도 0) | 정책 손실 | 가치 오차 | 엔트로피 | KL(증류) | 잘림 |\n"
                    "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n")
            for e in state["log"]:
                o.write(f"| {e['gen']} | {e['record_sec']} | {e['train_sec']} | {e.get('vs_rule_t1', '')} | {e.get('eval', '')} | "
                        f"{e['pl']:.4f} | {e['vl']:.4f} | {e['ent']:.3f} | {e['kl_ref']:.4f} | {e['clip']:.3f} |\n")


if __name__ == "__main__":
    main()
