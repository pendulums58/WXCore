# 부스터 카드로 만든 랜덤 대전용 시험 덱(공식 덱이 아니다). python tools/booster_deck.py WX04
# 루리그마다 순서대로·거꾸로 2개. 루리그 타입이 맞는 루리그, 색이 맞는 아츠·시그니·스펠, 모자라면 서번트
import json, re, sys
A = json.load(open(r'D:\Claude Workspace\WixossArchive\cards.json', encoding='utf8'))
nos = json.load(open('tools/card_nos.json', encoding='utf8'))
by = {c['card_no']: c for c in A}
SET = sys.argv[1]
CONF = {
    'WX02': [('タマ', ['白'], 1, 'tama'), ('花代/ユヅキ', ['赤', '緑'], 2, 'yuzuki'), ('エルドラ', ['青'], 42, 'eldora'), ('ウリス', ['黒'], 41, 'urith'), ('緑子', ['緑'], 4, 'midoriko')],
    'WX03': [('タマ', ['白'], 1, 'tama'), ('花代', ['赤'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('ウリス', ['黒'], 41, 'urith'), ('ウムル', ['黒'], 34, 'umr')],
    'WX04': [('タマ', ['白'], 1, 'tama'), ('ユヅキ', ['赤'], 25, 'yuzuki'), ('ミルルン', ['青'], 45, 'mirurun'), ('アン', ['緑'], 44, 'an'), ('イオナ', ['黒', '白'], 43, 'iona'), ('花代', ['赤'], 2, 'hanayo'), ('ウリス', ['黒'], 41, 'urith'), ('緑子', ['緑'], 4, 'midoriko'), ('ピルルク', ['青'], 3, 'piruluk')],
    'WX05': [('タマ', ['白'], 1, 'tama'), ('花代', ['赤'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('タマ', ['黒'], 1, 'tamayori'), ('ウリス', ['黒'], 41, 'urith'), ('ユヅキ', ['赤'], 25, 'yuzuki'), ('エルドラ', ['青'], 42, 'eldora'), ('ミルルン', ['青'], 45, 'mirurun'), ('アン', ['緑'], 44, 'an')],
    'WX06': [('タウィル', ['白'], 113, 'tawil'), ('ミルルン', ['青'], 45, 'mirurun'), ('アン', ['緑'], 44, 'an'), ('ウムル', ['黒'], 34, 'umr'), ('花代', ['赤'], 2, 'hanayo'), ('緑子', ['緑'], 4, 'midoriko')],
    'WX07': [('サシェ', ['白'], 87, 'sashe'), ('タマ', ['赤'], 1, 'tama'), ('ミルルン', ['青'], 45, 'mirurun'), ('緑子', ['緑'], 4, 'midoriko'), ('ウリス', ['黒'], 41, 'urith')],
    'WX08': [('花代', ['赤'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'), ('アン', ['緑'], 44, 'an'), ('ミュウ', ['黒'], 114, 'myu')],
    'WX09': [('タウィル', ['白'], 113, 'tawil'), ('ウムル', ['黒'], 34, 'umr'), ('リメンバ', ['白', '青'], 33, 'remember')],
    'WX10': [('タマ', ['赤', '白'], 1, 'tama'), ('エルドラ', ['青'], 42, 'eldora'), ('アイヤイ', ['緑'], 133, 'aiyai'), ('サシェ', ['白'], 87, 'sashe'), ('花代', ['赤'], 2, 'hanayo'), ('ミュウ', ['黒'], 114, 'myu')],
    'WX11': [('タマ', ['白'], 1, 'tama'), ('イオナ', ['白'], 43, 'yuki'), ('花代', ['赤'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('ウリス', ['黒'], 41, 'urith')],
    'WX12': [('タウィル', ['白'], 113, 'tawil'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki'), ('ピルルク', ['青', '黒'], 3, 'piruluk'), ('ウムル', ['黒'], 34, 'umr'), ('ミルルン', ['青'], 45, 'mirurun')],
    'WX13': [('ユヅキ', ['赤', '緑'], 25, 'yuzuki'), ('ハナレ', ['黒'], 167, 'hanare'), ('サシェ', ['白'], 87, 'sashe'), ('アイヤイ', ['緑'], 133, 'aiyai'), ('ミュウ', ['黒'], 114, 'myu')],
    'WX14': [('イオナ', ['白', '黒'], 43, 'iona'), ('ピルルク', ['青', '黒'], 3, 'piruluk'), ('花代', ['赤'], 2, 'hanayo'), ('タマ', ['白'], 1, 'tama'), ('緑子', ['緑'], 4, 'midoriko'), ('ハナレ', ['黒'], 167, 'hanare')],
    'WX15': [('リル', ['赤'], 214, 'ril'), ('あや', ['青'], 215, 'aya'), ('メル', ['緑'], 216, 'mel'), ('ナナシ', ['黒'], 218, 'nanashi')],
    'WX16': [('ドーナ', ['白'], 213, 'dona'), ('リル', ['赤'], 214, 'ril'), ('あや', ['青'], 215, 'aya'), ('ママ', ['緑'], 217, 'mama'), ('メル', ['緑'], 216, 'mel'), ('ナナシ', ['黒'], 218, 'nanashi')],
    'WX17': [('カーニバル', ['赤'], 0, 'carnival'), ('ピルルク', ['青'], 3, 'piruluk'), ('ドーナ', ['白'], 213, 'dona'), ('リル', ['赤'], 214, 'ril'), ('あや', ['青'], 215, 'aya'), ('ママ', ['緑'], 217, 'mama'), ('メル', ['緑'], 216, 'mel'), ('ナナシ', ['黒'], 218, 'nanashi')],
    'WX17': [('カーニバル', ['赤'], 240, 'carnival'), ('ピルルク', ['青'], 3, 'piruluk'), ('ドーナ', ['白'], 213, 'dona'), ('リル', ['赤'], 214, 'ril'), ('あや', ['青'], 215, 'aya'), ('ママ', ['緑'], 217, 'mama'), ('メル', ['緑'], 216, 'mel'), ('ナナシ', ['黒'], 218, 'nanashi')],
    'WX18': [('ウリス', ['黒'], 41, 'urith'), ('グズ子', ['黒'], 244, 'guzuko'), ('ミュウ', ['黒'], 114, 'myu'), ('花代', ['赤'], 2, 'hanayo'), ('カーニバル', ['赤'], 240, 'carnival'), ('ドーナ', ['白'], 213, 'dona')],
    'WX19': [('タマ', ['白', '赤'], 1, 'tama'), ('カーニバル', ['赤'], 240, 'carnival'), ('エルドラ', ['青'], 42, 'eldora'), ('イオナ', ['白'], 43, 'iona'), ('ママ', ['緑'], 217, 'mama'), ('グズ子', ['黒'], 244, 'guzuko'), ('ナナシ', ['黒'], 218, 'nanashi'), ('緑子', ['緑'], 4, 'midoriko')],
    'WX20': [('リル', ['赤'], 214, 'ril'), ('メル', ['緑'], 216, 'mel'), ('タマ', ['白'], 1, 'tama'), ('ウリス', ['黒'], 41, 'urith'), ('ナナシ', ['黒'], 218, 'nanashi'), ('あや', ['青'], 215, 'aya'), ('カーニバル', ['赤'], 240, 'carnival'), ('サシェ', ['白', '赤'], 87, 'sashe')],
    'WX21': [('ドーナ', ['白'], 213, 'dona'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki'), ('あや', ['青'], 215, 'aya'), ('ママ', ['緑'], 217, 'mama'), ('ナナシ', ['黒'], 218, 'nanashi'), ('タウィル', ['赤', '青', '緑'], 113, 'tawil'), ('エルドラ', ['青'], 42, 'eldora'), ('緑子', ['緑'], 4, 'midoriko')],
    'WX22': [('グズ子', ['黒'], 244, 'guzuko'), ('タウィル', ['赤', '青', '緑'], 113, 'tawil'), ('ミルルン', ['青'], 45, 'mirurun'), ('アイヤイ', ['緑'], 133, 'aiyai'), ('アン', ['緑', '白'], 44, 'an'), ('ハナレ', ['黒'], 167, 'hanare'), ('アルフォウ', ['黒'], 168, 'alfou'), ('ドーナ', ['白'], 213, 'dona')],
    # 번외(프로모): 그 세트에만 나온 카드로 시험(스크립트가 있는 것만)
    'PR': [('タマ', ['白'], 1, 'tama'), ('リメンバ', ['白', '青'], 33, 'remember'), ('アルフォウ', ['黒'], 168, 'alfou'), ('ウムル', ['白', '黒'], 34, 'umr'),
           ('花代', ['赤'], 2, 'hanayo'), ('緑子', ['緑'], 4, 'midoriko'), ('ミュウ', ['黒'], 114, 'myu'), ('ハナレ', ['黒'], 167, 'hanare'),
           ('タウィル', ['白', '黒'], 113, 'tawil'), ('ピルルク', ['青'], 3, 'piruluk')],
    'PR-K': [('タマ', ['白'], 1, 'tama'), ('ウムル', ['黒'], 34, 'umr'), ('花代', ['赤', '緑'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'),
             ('ウリス', ['黒'], 41, 'urith'), ('リル', ['赤'], 214, 'ril')],
    # 레벨 0은 SP33의 색 루리그(루리그 타입을 고른다)도 섞는다
    'SP': [('タマ', ['白'], 593, 'tama'), ('花代', ['赤'], 602, 'hanayo'), ('アン', ['緑', '白'], 44, 'an'), ('ユヅキ', ['赤'], 25, 'yuzuki'),
           ('リル', ['赤'], 214, 'ril'), ('メル', ['緑'], 610, 'mel'), ('あや', ['青'], 606, 'aya'), ('ナナシ', ['黒'], 615, 'nanashi'),
           ('ドーナ', ['白'], 213, 'dona'), ('カーニバル', ['赤'], 240, 'carnival'), ('エルドラ', ['青'], 42, 'eldora'), ('タウィル', ['赤'], 113, 'tawil')],
    'SPK': [('レイラ', ['赤'], 345, 'layla'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('タマ', ['白'], 1, 'tama'),
            ('リル', ['赤'], 214, 'ril'), ('カーニバル', ['黒'], 240, 'carnival'), ('リメンバ', ['青'], 33, 'remember'), ('グズ子', ['黒'], 244, 'guzuko'),
            ('イオナ', ['白'], 43, 'iona'), ('エルドラ', ['青'], 42, 'eldora'), ('ユヅキ', ['緑'], 25, 'yuzuki'), ('アン', ['緑'], 44, 'an'),
            ('ミルルン', ['青'], 45, 'mirurun'), ('サシェ', ['白'], 87, 'sashe'), ('アイヤイ', ['緑'], 133, 'aiyai'), ('ハナレ', ['黒'], 167, 'hanare')],
    'WXK11': [('タマ', ['白'], 1, 'tama'), ('花代', ['赤'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('ウリス', ['黒'], 41, 'urith')],
    'WXK10': [('にじさんじ', ['白'], 1096, 'nijisanji'), ('花代', ['赤'], 1026, 'hanayo'), ('リメンバ', ['青'], 33, 'remember'), ('緑子', ['緑'], 4, 'midoriko'), ('カーニバル', ['黒'], 240, 'carnival'), ('タマ', ['白', '青'], 1, 'tama')],
    'WXK09': [('タマ', ['青'], 1028, 'tama'), ('ピルルク', ['緑'], 1029, 'piruluk'), ('アルフォウ', ['黒'], 168, 'alfou'), ('ウムル', ['黒', '白'], 34, 'umr')],
    'WXK08': [('にじさんじ', ['白'], 382, 'nijisanji'), ('タウィル', ['赤'], 113, 'tawil'), ('ナナシ', ['黒'], 218, 'nanashi'), ('タマ', ['白'], 1, 'tama'), ('あや', ['青'], 215, 'aya')],
    'WXK07': [('花代', ['赤'], 1026, 'hanayo'), ('メル', ['緑'], 216, 'mel'), ('ミュウ', ['黒'], 114, 'myu'), ('リル', ['赤'], 214, 'ril'), ('グズ子', ['黒'], 244, 'guzuko'), ('タマ', ['黒'], 1, 'tamayori'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki')],
    'WXK06': [('エマ', ['白'], 1710, 'emma'), ('ウムル', ['青'], 34, 'umr'), ('ウリス', ['黒'], 41, 'urith'), ('イオナ', ['黒'], 43, 'iona'), ('ピルルク', ['青', '黒'], 3, 'piruluk')],
    'WXK05': [('タマ', ['白'], 1, 'tama'), ('イオナ', ['白'], 43, 'iona'), ('LoV', ['赤'], 362, 'lov'), ('エルドラ', ['青'], 42, 'eldora'), ('ユヅキ', ['緑'], 25, 'yuzuki'), ('カーニバル', ['黒'], 240, 'carnival')],
    'WXK04': [('イオナ', ['白'], 43, 'iona'), ('LoV', ['赤'], 362, 'lov'), ('エルドラ', ['青'], 42, 'eldora'), ('ユヅキ', ['緑'], 25, 'yuzuki')],
    'WXK03': [('タマ', ['白'], 1, 'tama'), ('リル', ['赤'], 214, 'ril'), ('レイラ', ['赤'], 345, 'layla'), ('ピルルク', ['青'], 3, 'piruluk'), ('リメンバ', ['青'], 33, 'remember'),
              ('緑子', ['緑'], 4, 'midoriko'), ('カーニバル', ['黒'], 240, 'carnival'), ('グズ子', ['黒'], 244, 'guzuko'), ('夢限', ['無', '白', '黒'], 320, 'mugen')],
    'WXK02': [('タマ', ['白'], 1, 'tama'), ('リル', ['赤'], 214, 'ril'), ('リメンバ', ['青'], 33, 'remember'), ('カーニバル', ['黒'], 240, 'carnival')],
    'WXK01': [('レイラ', ['赤'], 345, 'layla'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('グズ子', ['黒'], 244, 'guzuko')],
    'WXEX1': [('タマ', ['白', '赤'], 1, 'tama'), ('リメンバ', ['白', '青'], 33, 'remember'), ('タウィル', ['白', '黒'], 113, 'tawil'), ('サシェ', ['白'], 87, 'sashe'),
              ('ドーナ', ['白'], 213, 'dona'), ('花代', ['赤'], 2, 'hanayo'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki'), ('リル', ['赤'], 214, 'ril'),
              ('カーニバル', ['赤'], 240, 'carnival'), ('レイラ', ['赤'], 345, 'layla'), ('ピルルク', ['青'], 3, 'piruluk'), ('エルドラ', ['青'], 42, 'eldora'),
              ('ミルルン', ['青'], 45, 'mirurun'), ('あや', ['青'], 215, 'aya'), ('緑子', ['緑'], 4, 'midoriko'), ('アン', ['緑', '白'], 44, 'an'),
              ('アイヤイ', ['緑'], 133, 'aiyai'), ('メル', ['緑'], 216, 'mel'), ('ママ', ['緑'], 217, 'mama'), ('ウリス', ['黒'], 41, 'urith'),
              ('イオナ', ['黒', '白'], 43, 'iona'), ('ウムル', ['黒'], 34, 'umr'), ('ミュウ', ['黒'], 114, 'myu'), ('アルフォウ', ['黒'], 168, 'alfou'),
              ('ハナレ', ['黒'], 167, 'hanare'), ('ナナシ', ['黒'], 218, 'nanashi'), ('グズ子', ['黒'], 244, 'guzuko')],
    'WX24-P1': [('タマ', ['白'], 1, 'tama'), ('花代', ['赤'], 2, 'hanayo'), ('ピルルク', ['青'], 3, 'piruluk'), ('緑子', ['緑'], 4, 'midoriko'), ('ウリス', ['黒'], 41, 'urith')],
    'WX24-P2': [('るう子', ['白'], 916, 'ruuko'), ('ユヅキ', ['赤'], 25, 'yuzuki'), ('あきら', ['青'], 917, 'akira'), ('ひとえ', ['緑'], 922, 'hitoe'), ('イオナ', ['黒'], 43, 'iona')],
    'WX24-P3': [('リメンバ', ['白'], 3513, 'remember'), ('ちより', ['赤'], 918, 'chiyori'), ('エルドラ', ['青'], 24, 'eldora'), ('アン', ['緑'], 44, 'an'), ('アルフォウ', ['黒'], 168, 'alfou')],
    # 2색 아츠·시그니가 들어가게 두 색(MIX)
    'WX24-P4': [('タマ', ['白', '赤'], 1, 'tama'), ('るう子', ['白', '青'], 916, 'ruuko'), ('リメンバ', ['白', '黒'], 3513, 'remember'), ('花代', ['赤', '青'], 2, 'hanayo'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki'),
                ('ちより', ['赤', '黒'], 918, 'chiyori'), ('ピルルク', ['青', '緑'], 3, 'piruluk'), ('あきら', ['青', '黒'], 917, 'akira'), ('エルドラ', ['青', '白'], 24, 'eldora'), ('緑子', ['緑', '白'], 4, 'midoriko'),
                ('ひとえ', ['緑', '黒'], 922, 'hitoe'), ('アン', ['緑', '青'], 44, 'an'), ('ウリス', ['黒', '白'], 41, 'urith'), ('イオナ', ['黒', '赤'], 43, 'iona'), ('アルフォウ', ['黒', '緑'], 168, 'alfou'),
                ('タマ', ['白'], 1, 'tama_w')],
    'WX25-P1': [('タウィル', ['白'], 113, 'tawil'), ('タマ', ['赤'], 1193, 'tama'), ('ミルルン', ['青'], 45, 'mirurun'), ('アト', ['緑'], 633, 'ato'),
                ('ウムル', ['黒'], 34, 'umr'), ('ヤミノ', ['黒'], 923, 'yamino')],
    'WX25-P2': [('サシェ', ['白'], 87, 'sashe'), ('ララ・ルー', ['赤'], 131, 'lalaru'), ('ソウイ', ['青'], 132, 'soui'), ('アイヤイ', ['緑'], 133, 'aiyai'),
                ('ミュウ', ['黒'], 114, 'myu'), ('ピルルク', ['青', '黒'], 3, 'piruluk')],
    'WX25-P3': [('イオナ', ['白'], 140, 'yuki'), ('ヒラナ', ['赤'], 308, 'hirana'), ('みこみこ', ['青'], 689, 'mikomiko'), ('ウリス', ['黒'], 41, 'urith'),
                ('ハナレ', ['黒'], 167, 'hanare'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki')],
    'WX25-CP1': [('サオリ', ['白'], 3723, 'key_saori'), ('ミヤコ', ['青'], 3727, 'key_miyako'), ('ユカリ', ['緑'], 3731, 'key_yukari'),
                 ('シュン', ['黒'], 3735, 'key_shun')],
    'WX26-CP1': [('ネージュ', ['白'], 4197, 'key_neige'), ('ジール', ['赤'], 4201, 'key_zeal'), ('リップル', ['青'], 4205, 'key_ripple'),
                 ('ミーティア', ['緑'], 4209, 'key_meteor'), ('ヴィオラ', ['黒'], 4213, 'key_viola')],
    'WXEX2': [('タマ', ['白', '赤'], 1, 'tama'), ('リメンバ', ['白', '青'], 33, 'remember'), ('タウィル', ['白', '黒'], 113, 'tawil'), ('サシェ', ['白'], 87, 'sashe'),
              ('ドーナ', ['白'], 213, 'dona'), ('花代', ['赤'], 2, 'hanayo'), ('ユヅキ', ['赤', '緑'], 25, 'yuzuki'), ('リル', ['赤'], 214, 'ril'),
              ('カーニバル', ['赤'], 240, 'carnival'), ('レイラ', ['赤'], 345, 'layla'), ('ピルルク', ['青'], 3, 'piruluk'), ('エルドラ', ['青'], 42, 'eldora'),
              ('ミルルン', ['青'], 45, 'mirurun'), ('あや', ['青'], 215, 'aya'), ('緑子', ['緑'], 4, 'midoriko'), ('アン', ['緑', '白'], 44, 'an'),
              ('アイヤイ', ['緑'], 133, 'aiyai'), ('メル', ['緑'], 216, 'mel'), ('ママ', ['緑'], 217, 'mama'), ('ウリス', ['黒'], 41, 'urith'),
              ('イオナ', ['黒', '白'], 43, 'iona'), ('ウムル', ['黒'], 34, 'umr'), ('ミュウ', ['黒'], 114, 'myu'), ('アルフォウ', ['黒'], 168, 'alfou'),
              ('ハナレ', ['黒'], 167, 'hanare'), ('ナナシ', ['黒'], 218, 'nanashi'), ('グズ子', ['黒'], 244, 'guzuko')],
}[SET]
# 키 세트(번외·WXK)는 키도 루리그 덱에 넣고 루리그는 5장까지
KEYSET = not SET.startswith('WX') or SET.startswith('WXK')
MIX = SET == 'WX24-P4'  # 카드의 색이 모두 덱 색 안에 있으면 된다(2색 카드)
FILL = ['WX01-100', 'WX01-051', 'WX01-101', 'WX01-102']


def entry(no, n):
    c, i = nos[no]
    return [c, n] + ([i] if i > 1 else [])


def lb(no):
    return any('ライフバースト：' in s for s in by[no]['skills'])


cards = [c for c in A if re.fullmatch(SET + (r'\d{2}-\d{3}' if SET == 'SP' else r'\d{2}-\d{2}[AB]?' if SET == 'SPK' else r'\d{3}[AB]?' if SET.endswith('K') else r'-\d{2}(Re)?' if SET.startswith('WXEX') else r'-\d{3}A?'), c['card_no'])]  # A = 양면 카드의 앞면(WXK03-003A)
if SET in ('SP', 'SPK'):  # 재록이 아닌 것(번외에만 나온 카드)만
    import collections as _co
    _all = _co.defaultdict(list)
    for _no, (_cid, _) in nos.items():
        _all[_cid].append(_no)
    cards = [c for c in cards if all(re.match(r'(PR|SP)', n) for n in _all[nos[c['card_no']][0]])]
if not SET.startswith('WX'):
    import os as _os
    cards = [c for c in cards if _os.path.exists('script/c%d.lua' % nos[c['card_no']][0])]
# 모자라면 앞 부스터(같은 색·루리그 타입) 카드로 채운다. 스크립트가 있는 카드만
import os
PREV = [c for c in A if re.fullmatch(r'WX0[1-9]-\d{3}', c['card_no']) and (c['card_no'][:4] < SET[:4] or not SET.startswith('WX'))
        and os.path.exists('script/c%d.lua' % nos[c['card_no']][0])]
for (lt, cols, zero, name), rev in [(x, r) for r in (False, True) for x in CONF]:
    types = lt.split('/')
    ok_lim = lambda d: d.get('限定条件', '-').replace('限定', '') in ['-', ''] + types + [lt]
    order = cards[::-1] if rev else cards
    lrig = [c['card_no'] for c in cards + PREV if c['data']['カード種類'] == 'ルリグ' and lt in c['data'].get('カードタイプ', '').split('/')]  # 「タウィル/ウムル」 같은 겸용도
    seen = {zero}  # 레벨 0은 따로 넣는다
    lrig = [no for no in lrig if not (nos[no][0] in seen or seen.add(nos[no][0]))]
    kinds = ('アーツ', 'キー', 'レゾナ') if KEYSET else ('アーツ', 'レゾナ')
    fit = lambda s: all(x in cols + ['無'] for x in re.findall('[白赤青緑黒無]', s)) if MIX else (s in cols or s == '無')
    arts = [c['card_no'] for c in order if c['data']['カード種類'] in kinds and fit(c['data']['色']) and ok_lim(c['data'])
            and not any('使用禁止' in f['q'] + f['a'] for f in c.get('faq', []))]
    # 이름이 같은 판본(프로모 재록 등)은 한 장만
    base = lambda no: re.sub(r'（[^）]*）$', '', by[no]['name'])
    names = set()
    arts = [no for no in arts if not (base(no) in names or names.add(base(no)))]
    L = [entry(no, 1) for no in lrig[:5 if KEYSET else 9]]  # 번외는 아츠·키 자리를 남긴다
    if SET.startswith(('WX24', 'WX25')):  # 연도식 부스터: 레벨 1~3(P4부터 4도) 한 장씩, 나머지는 아츠
        lv = lambda no: by[no]['data'].get('レベル')
        line = {}
        # 다른 WX24 세트의 루리그(스크립트가 있거나 능력이 없는 것). 이 세트에 레벨 3이 있으면 레벨 3은 이 세트 것, 레벨 4는 이 세트 것만
        other = [c['card_no'] for c in A if re.fullmatch(r'WX2[45]-(P|D)\d-\d{2,3}', c['card_no']) and c['card_no'] in nos and c['data']['カード種類'] == 'ルリグ'
                 and lt in c['data'].get('カードタイプ', '').split('/')
                 and (os.path.exists('script/c%d.lua' % nos[c['card_no']][0]) or not any(s.strip() and not s.startswith('（') for s in c.get('skills') or []))]
        has3 = any(lv(no) == '3' and no.startswith(SET) for no in lrig)
        for no in [n for n in lrig if n.startswith(SET)] + other + lrig:
            if lv(no) in ('1', '2', '3', '4') and lv(no) not in line and not (lv(no) == '3' and has3 and not no.startswith(SET))                     and not (lv(no) == '4' and not no.startswith(SET)):
                line[lv(no)] = no
        L = [entry(line[x], 1) for x in sorted(line)]
    L += [[zero, 1]] + [entry(no, 1) for no in arts[:9 - len(L)]]
    main, nlb = [], 0
    for c in order + PREV:
        d = c['data']
        if any(m[0] == nos[c['card_no']][0] for m in main):
            continue
        # WX25-CP1·WX26-CP1은 무색 스펠(《物語の起動》·《力を貸して！》)도
        if d['カード種類'] not in ('シグニ', 'スペル') or not (fit(d['色']) if MIX else d['色'] in cols + (['無'] if SET in ('WX25-CP1', 'WX26-CP1') else [])) or not ok_lim(d):
            continue
        if any('使用禁止' in f['q'] + f['a'] for f in c.get('faq', [])) or (lb(c['card_no']) and nlb >= 4):
            continue
        nlb += lb(c['card_no'])
        main.append(entry(c['card_no'], 4))
        if len(main) == 10:
            break
    for no in FILL:
        if len(main) < 10 and not (lb(no) and nlb >= 5):
            nlb += lb(no)
            main.append(entry(no, 4))
    for c in PREV:  # 그래도 모자라면 앞 부스터의 라이프 버스트 없는 같은 색 시그니
        if len(main) < 10 and c['data']['カード種類'] == 'シグニ' and c['data']['色'] in cols and not lb(c['card_no'])                 and ok_lim(c['data']) and not any(m[0] == nos[c['card_no']][0] for m in main):
            main.append(entry(c['card_no'], 4))
    f = 'decks/%s_%s%s.json' % (SET, name, '2' if rev else '')
    open(f, 'w', encoding='utf8', newline='\n').write(json.dumps({
        'name': '%s %s (시험 덱%s)' % (SET, lt, ' 2' if rev else ''), 'format': 'allstar', 'lrig': L, 'main': main,
        'start_lrig': {'center': zero, 'assist': []}}, ensure_ascii=False).replace('], [', '],\n  [') + '\n')
    print(f, len(L), sum(m[1] for m in main), 'LB 종류', nlb)
