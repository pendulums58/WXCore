#!/usr/bin/env python3
"""
디바 부스터 카드로 만든 랜덤 대전용 시험 덱(공식 덱이 아니다). python tools/diva_deck.py WXDi-P00

- 루리그 3체(센터 + 어시스트 2). 센터는 그 루리그 타입의 레벨 0~3, 어시스트는 레벨 0~2. 이 세트의 카드를 먼저, 모자라면 다른 디바 세트에서
- 남는 자리(12장까지, 레벨 0 루리그 3장이면 피스 2장 더)는 이 세트의 피스(색이 맞는 것)
- 순서대로·거꾸로·가운데부터 3개씩. 메인은 루리그 색의 시그니·스펠 10종×4(라이프 버스트는 サーバント ＃까지 5종), 이 세트를 먼저, 모자라면 다른 디바 세트·サーバント
- 스크립트가 있거나 능력이 없는 카드만 넣는다
"""
import json
import os
import re
import sys

A = json.load(open(r'D:\Claude Workspace\WixossArchive\cards.json', encoding='utf8'))
A = A if isinstance(A, list) else list(A.values())
nos = json.load(open('tools/card_nos.json', encoding='utf8'))
SET = sys.argv[1]
# (이름, 센터 루리그 타입, 어시스트 루리그 타입 2개, 색)
CONF = {
    'WXDi-P00': [('tawil', 'タウィル', ['ウムル', 'アト'], ['赤', '青', '緑']), ('umr', 'ウムル', ['タウィル', 'アト'], ['赤', '青', '緑']),
                 ('ato', 'アト', ['タウィル', 'ウムル'], ['赤', '青', '緑']), ('rize', 'リゼ', ['アンジュ', 'とこ'], ['白', '黒']),
                 ('ange', 'アンジュ', ['リゼ', 'とこ'], ['白', '黒']), ('toko', 'とこ', ['リゼ', 'アンジュ'], ['白', '黒'])],
    'WXDi-P01': [('hirana', 'ヒラナ', ['アキノ', 'レイ'], ['赤', '白', '青']), ('akino', 'アキノ', ['ヒラナ', 'レイ'], ['赤', '白', '青']),
                 ('lion', 'LION', ['LOVIT', 'WOLF'], ['白', '赤', '緑']), ('lovit', 'LOVIT', ['LION', 'WOLF'], ['白', '赤', '緑']),
                 ('tamago', 'タマゴ', ['ノヴァ', 'バン'], ['青', '白', '緑']), ('nova', 'ノヴァ', ['タマゴ', 'バン'], ['青', '白', '緑']),
                 ('muzica', 'ムジカ', ['マドカ', 'サンガ'], ['黒', '青', '緑']), ('sanga', 'サンガ', ['ムジカ', 'マドカ'], ['黒', '青', '緑'])],
    'WXDi-P02': [('akino', 'アキノ', ['ヒラナ', 'レイ'], ['白', '赤', '青']), ('lovit', 'LOVIT', ['LION', 'WOLF'], ['赤', '白', '緑']),
                 ('ban', 'バン', ['タマゴ', 'ノヴァ'], ['緑', '青', '白']), ('madoka', 'マドカ', ['ムジカ', 'サンガ'], ['青', '黒', '緑'])],
    'WXDi-P03': [('rei', 'レイ', ['アキノ', 'ヒラナ'], ['青', '白', '赤']), ('wolf', 'WOLF', ['LION', 'LOVIT'], ['緑', '白', '赤']),
                 ('nova', 'ノヴァ', ['タマゴ', 'バン'], ['白', '青', '緑']), ('sanga', 'サンガ', ['マドカ', 'ムジカ'], ['緑', '青', '黒'])],
    'WXDi-P04': [('akino', 'アキノ', ['ヒラナ', 'レイ'], ['白', '赤', '青']), ('lion', 'LION', ['LOVIT', 'WOLF'], ['白', '赤', '緑']),
                 ('tamago', 'タマゴ', ['ノヴァ', 'バン'], ['青', '白', '緑']), ('madoka', 'マドカ', ['ムジカ', 'サンガ'], ['青', '黒', '緑']),
                 ('deus', 'デウス', ['マキナ', 'エクス'], ['黒', '赤']), ('makina', 'マキナ', ['デウス', 'エクス'], ['黒', '赤']),
                 ('ato', 'アト', ['タウィル', 'ウムル'], ['緑', '赤', '青'])],
    'WXDi-P05': [('hirana', 'ヒラナ', ['アキノ', 'レイ'], ['赤', '白', '青']), ('wolf', 'WOLF', ['LION', 'LOVIT'], ['緑', '白', '赤']),
                 ('nova', 'ノヴァ', ['タマゴ', 'バン'], ['白', '青', '緑']), ('muzica', 'ムジカ', ['マドカ', 'サンガ'], ['黒', '青', '緑']),
                 ('mikomiko', 'みこみこ', ['ゆかゆか', 'まほまほ'], ['青', '白', '黒']), ('tawil', 'タウィル', ['ウムル', 'アト'], ['赤', '青', '緑']),
                 ('umr', 'ウムル', ['タウィル', 'アト'], ['青', '赤', '緑'])],
    'WXDi-P06': [('rei', 'レイ', ['アキノ', 'ヒラナ'], ['青', '白', '赤']), ('lovit', 'LOVIT', ['LION', 'WOLF'], ['赤', '白', '緑']),
                 ('ban', 'バン', ['タマゴ', 'ノヴァ'], ['緑', '青', '白']), ('sanga', 'サンガ', ['ムジカ', 'マドカ'], ['緑', '黒', '青']),
                 ('yuzuki', 'ユヅキ', ['花代', '緑子'], ['赤', '緑']), ('piruluk', 'ピルルク', ['ゆかゆか', 'まほまほ'], ['青', '白', '黒']),
                 ('urith', 'ウリス', ['まほまほ', 'ゆかゆか'], ['黒', '白', '青'])],
    'WXDi-P07': [('mahomaho', 'まほまほ', ['ナナシ', 'みこみこ'], ['黒', '青', '白']), ('ril', 'リル', ['メル', 'ナナシ'], ['赤', '緑', '黒']),
                 ('dona', 'ドーナ', ['みこみこ', 'メル'], ['白', '青', '緑']), ('aya', 'あや', ['みこみこ', 'ナナシ'], ['青', '黒', '白']),
                 ('mel', 'メル', ['みこみこ', 'ナナシ'], ['緑', '青', '黒']), ('nanashi', 'ナナシ', ['メル', 'みこみこ'], ['黒', '緑', '青'])],
    'WXDi-P08': [('yukayuka', 'ゆかゆか', ['タマ', 'ピルルク'], ['白', '赤', '青']), ('eldora', 'エルドラ', ['ピルルク', 'リル'], ['青', '白', '赤']),
                 ('ann', 'アン', ['タマ', 'リル'], ['緑', '白', '赤']), ('iona', 'イオナ', ['リル', 'ピルルク'], ['黒', '赤', '青'])],
    'WXDi-P09': [('carnival', 'カーニバル', ['ドーナ', 'あや'], ['赤', '白', '青']), ('leila', 'レイラ', ['ドーナ', 'あや'], ['赤', '白', '青']),
                 ('mel', 'メル', ['ドーナ', 'あや'], ['緑', '白', '青']), ('mama', 'ママ', ['ドーナ', 'あや'], ['緑', '白', '青']),
                 ('nanashi', 'ナナシ', ['あや', 'ドーナ'], ['黒', '青', '白']), ('guzuko', 'グズ子', ['あや', 'ドーナ'], ['黒', '青', '白'])],
    'WXDi-P10': [('remember', 'リメンバ', ['ユヅキ', 'ウリス'], ['白', '赤', '黒']), ('hanayo', '花代', ['ユヅキ', 'ウリス'], ['赤', '黒']),
                 ('mirurun', 'ミルルン', ['ユヅキ', 'ウリス'], ['青', '赤', '黒']), ('midoriko', '緑子', ['ユヅキ', 'ウリス'], ['緑', '赤', '黒']),
                 ('hanare', 'ハナレ', ['ウリス', 'ユヅキ'], ['黒', '赤'])],
    'WXDi-P11': [('sashe', 'サシェ', ['カーニバル', 'アン'], ['白', '赤', '緑']), ('piruluk', 'ピルルク', ['カーニバル', 'アン'], ['青', '赤', '緑']),
                 ('aiyai', 'アイヤイ', ['アン', 'カーニバル'], ['緑', '赤']), ('alfou', 'アルフォウ', ['カーニバル', 'アン'], ['黒', '赤', '緑']),
                 ('myu', 'ミュウ', ['カーニバル', 'アン'], ['黒', '赤', '緑'])],
    'WXDi-P12': [('yuki', 'イオナ', ['レイラ', 'エルドラ'], ['白', '赤', '青']), ('hanayo', '花代', ['エルドラ', 'アイヤイ'], ['赤', '青', '緑']),
                 ('mikomiko', 'みこみこ', ['レイラ', 'アイヤイ'], ['青', '赤', '緑']), ('mel', 'メル', ['レイラ', 'エルドラ'], ['緑', '赤', '青']),
                 ('tama', 'タマ', ['レイラ', 'エルドラ'], ['黒', '赤', '青'])],
    'WXDi-P13': [('remember', 'リメンバ', ['サシェ', 'イオナ'], ['白', '黒']), ('hirana', 'ヒラナ', ['サシェ', 'ミュウ'], ['赤', '白', '黒']),
                 ('piruluk', 'ピルルク', ['サシェ', 'イオナ'], ['青', '白', '黒']), ('midoriko', '緑子', ['サシェ', 'ミュウ'], ['緑', '白', '黒']),
                 ('nanashi', 'ナナシ', ['イオナ', 'ミュウ'], ['黒'])],
    'WXDi-P14': [('yuzuki', 'ユヅキ', ['ミルルン', 'ママ'], ['赤', '青', '緑']), ('piruluk', 'ピルルク', ['ミルルン', 'グズ子'], ['青', '黒']),
                 ('ann', 'アン', ['ママ', 'グズ子'], ['緑', '黒']), ('urith', 'ウリス', ['グズ子', 'ミルルン'], ['黒', '青']),
                 ('akino', 'アキノ', ['ミルルン', 'ママ'], ['白', '青', '緑'])],
    'WXDi-P15': [('ril', 'リル', ['リメンバ', 'アルフォウ'], ['赤', '白', '黒']), ('eldora', 'エルドラ', ['リメンバ', 'ハナレ'], ['青', '白', '黒']),
                 ('carnival', 'カーニバル', ['アルフォウ', 'リメンバ'], ['緑', '黒', '白']), ('guzuko', 'グズ子', ['アルフォウ', 'ハナレ'], ['黒']),
                 ('lion', 'LION', ['リメンバ', 'ハナレ'], ['白', '黒']), ('tamago', 'タマゴ', ['リメンバ', 'アルフォウ'], ['青', '白', '黒'])],
    'WXDi-P16': [('tawil', 'タウィル', ['ガブリエラ', 'ミカエラ'], ['白', '青']), ('gabriela', 'ガブリエラ', ['アザエラ', 'ミカエラ'], ['白', '赤', '青']),
                 ('azaela', 'アザエラ', ['ガブリエラ', 'ミカエラ'], ['赤', '白', '青']), ('michaela', 'ミカエラ', ['ガブリエラ', 'アザエラ'], ['青', '白', '赤']),
                 ('ato', 'アト', ['アザエラ', 'ミカエラ'], ['緑', '赤', '青']), ('umr', 'ウムル', ['ガブリエラ', 'ミカエラ'], ['黒', '白', '青'])],
    # WX24부터는 《ディーヴァアイコン》도 붙은 연도식 부스터
    'WX24-P1': [('tama', 'タマ', ['花代', '緑子'], ['白', '赤', '緑']), ('hanayo', '花代', ['タマ', 'ピルルク'], ['赤', '白', '青']),
                ('piruluk', 'ピルルク', ['タマ', '花代'], ['青', '白', '赤']), ('midoriko', '緑子', ['タマ', '花代'], ['緑', '白', '赤']),
                ('urith', 'ウリス', ['花代', '緑子'], ['黒', '赤', '緑'])],
    'WX24-P2': [('ruuko', 'るう子', ['ユヅキ', 'ピルルク'], ['白', '赤', '青']), ('yuzuki', 'ユヅキ', ['ピルルク', 'ウリス'], ['赤', '青', '黒']),
                ('akira', 'あきら', ['ユヅキ', 'ウリス'], ['青', '赤', '黒']), ('hitoe', 'ひとえ', ['ユヅキ', 'ピルルク'], ['緑', '赤', '青']),
                ('iona', 'イオナ', ['ユヅキ', 'ピルルク'], ['黒', '赤', '青'])],
    'WX24-P3': [('remember', 'リメンバ', ['エルドラ', 'アン'], ['白', '青', '緑']), ('chiyori', 'ちより', ['エルドラ', 'イオナ'], ['赤', '青', '黒']),
                ('eldora', 'エルドラ', ['アン', 'イオナ'], ['青', '緑', '黒']), ('an', 'アン', ['エルドラ', 'イオナ'], ['緑', '青', '黒']),
                ('alfou', 'アルフォウ', ['エルドラ', 'アン'], ['黒', '青', '緑'])],
    # 레벨 4 센터면 루리그 덱 10장에 맞게 두 번째 어시스트는 레벨 1까지
    'WX24-P4': [('tama', 'タマ', ['リメンバ', 'ミルルン'], ['白', '青']), ('eldora', 'エルドラ', ['ミルルン', 'アルフォウ'], ['青', '黒']),
                ('yuzuki', 'ユヅキ', ['ハナレ', 'みこみこ'], ['赤', '黒', '青']), ('urith', 'ウリス', ['アルフォウ', 'みこみこ'], ['黒', '青']),
                ('midoriko', '緑子', ['みこみこ', 'リメンバ'], ['緑', '青', '白'])],
    'WX25-P1': [('tawil', 'タウィル', ['リル', 'メル'], ['白', '赤', '緑']), ('tama', 'タマ', ['メル', 'ナナシ'], ['赤', '緑', '黒']),
                ('mirurun', 'ミルルン', ['リル', 'ナナシ'], ['青', '赤', '黒']), ('ato', 'アト', ['リル', 'ナナシ'], ['緑', '赤', '黒']),
                ('umr', 'ウムル', ['メル', 'リル'], ['黒', '緑', '赤']), ('yamino', 'ヤミノ', ['ナナシ', 'メル'], ['黒', '緑', '赤'])],
}[SET]
SERVANT = 'WXDi-D01-020'  # サーバント ＃


def usable(c):
    cid = nos[c['card_no']][0]
    # 양면 카드의 뒷면(WXDi-P13-004B 등)은 덱에 넣지 않는다
    no = c['card_no'][:-1] if c['card_no'].endswith('U') else c['card_no']  # 판본 U(WXDi-P16-001BU)도
    if no.endswith('B') and no[:-1] + 'A' in nos:
        return False
    return os.path.exists('script/c%d.lua' % cid) or not any(s.strip() for s in c.get('skills') or [])


def lb(c):
    return any('ライフバースト：' in s for s in c.get('skills') or [])


def entry(no, n):
    c, i = nos[no]
    return [c, n] + ([i] if i > 1 else [])


diva = [c for c in A if c['card_no'].startswith(('WXDi-', 'SPDi', 'PR-Di', 'WX24-', 'WX25-')) and c['card_no'] in nos and usable(c)]
here = [c for c in diva if c['card_no'].startswith(SET + '-')]
rest = [c for c in diva if not c['card_no'].startswith(SET + '-')]
rest.sort(key=lambda c: not c['card_no'].startswith('WXDi-'))  # 정규 디바 세트 먼저(프로모는 나중)
if SET in ('WX24-P4', 'WX25-P1'):  # 레벨 4 센터·연도식 루리그의 아래 레벨은 같은 연도식 루리그(색이 맞는 것)
    rest.sort(key=lambda c: not c['card_no'].startswith(SET[:5]))
pool = here + rest


def lv(c):
    v = c['data'].get('レベル', '-')
    return int(v) if v.isdigit() else -1


def pick_lrig(lt, kinds, levels):
    out = {}
    for c in pool:
        d = c['data']
        if d['カード種類'] in kinds and lt in d.get('カードタイプ', '').split('/') and lv(c) in levels and lv(c) not in out:
            out[lv(c)] = c['card_no']
    return [out[x] for x in sorted(out)]


ORDERS = [here, here[::-1], here[len(here) // 2:] + here[:len(here) // 2]]  # 순서대로·거꾸로·가운데부터
for (name, center, assists, cols), k in [(x, k) for k in range(3) for x in CONF]:
    pool = ORDERS[k] + rest
    c_line = pick_lrig(center, ('ルリグ',), (0, 1, 2, 3, 4) if SET == 'WX24-P4' else (0, 1, 2, 3))
    lv4 = len(c_line) > 4
    lrig, start = [entry(no, 1) for no in c_line], {'center': nos[c_line[0]][0], 'assist': []}
    for i, a in enumerate(assists):
        zero = pick_lrig(a, ('ルリグ',), (0,))
        line = zero + pick_lrig(a, ('アシストルリグ',), (1,) if lv4 and i == 1 else (1, 2))
        lrig += [entry(no, 1) for no in line]
        start['assist'].append(nos[zero[0]][0])
    seen, has_team = set(), False
    for c in ORDERS[k]:
        d = c['data']
        if len(lrig) >= 12 or len(seen) >= 2:  # 피스는 2장까지
            break
        team = any('【チーム】' in t or '【ドリームチーム】' in t for t in c.get('skills') or [])
        if d['カード種類'] == 'ピース' and all(x in cols + ['無'] for x in re.findall('[白赤青緑黒無]', d['色'])) and c['name'] not in seen:
            if team and has_team:  # 【チーム】·【ドリームチーム】 피스는 합계 1장까지
                continue
            has_team |= team
            seen.add(c['name'])
            lrig.append(entry(c['card_no'], 1))
    # 그래도 남는 자리는 이 세트의 아츠(색이 맞는 것). 피스를 뺀 루리그 덱은 10장까지
    npiece = len(seen)
    for c in ORDERS[k]:
        d = c['data']
        if len(lrig) >= 12 or len(lrig) - npiece >= 10:
            break
        if d['カード種類'] == 'アーツ' and all(x in cols + ['無'] for x in re.findall('[白赤青緑黒無]', d['色'])) and c['name'] not in seen:
            seen.add(c['name'])
            lrig.append(entry(c['card_no'], 1))
    main, nlb, names = [], 0, set()
    for c in pool:
        d = c['data']
        if d['カード種類'] not in ('シグニ', 'スペル') or not any(x in d['色'] for x in cols) or c['name'] in names:
            continue
        if any(x not in cols for x in re.findall('[白赤青緑黒]', d['色'])):
            continue
        if lb(c) and nlb >= 4:  # サーバント ＃까지 라이프 버스트 20장
            continue
        names.add(c['name'])
        nlb += lb(c)
        main.append(entry(c['card_no'], 4))
        if len(main) == 9:
            break
    main.append(entry(SERVANT, 4))
    f = 'decks/%s_%s%s.json' % (SET, name, str(k + 1) if k else '')
    open(f, 'w', encoding='utf8', newline='\n').write(json.dumps({
        'name': '%s %s (시험 덱%s)' % (SET, center, ' %d' % (k + 1) if k else ''), 'format': 'diva', 'lrig': lrig, 'main': main, 'start_lrig': start},
        ensure_ascii=False).replace('], [', '],\n  [') + '\n')
    print(f, len(lrig), sum(m[1] for m in main), 'LB 종류', nlb)
