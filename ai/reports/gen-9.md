# 학습 세대 9

- 덱 풀: `AI_*` 5개, 후보 쌍 4개 × 챔피언과 400판, 실패 0판
- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 2000판 **49.2%**, 구축덱 풀 1000판 49.9%
- 신뢰 하한(승률 − 1.64×표준오차, 자리 바꾼 쌍 단위): 48.2%
- 결과: 채택 안 함(신뢰 하한이 50% 이하)

## 후보 쌍 승률(챔피언 상대)

| 쌍 | + | − |
| --- | --- | --- |
| 1 | 45% | 47.3% |
| 2 | 48.8% | 50.2% |
| 3 | 47.8% | 47% |
| 4 | 51.8% | 48.5% |

## 많이 움직인 값(σ 대비)

| 이름 | 전 | 후 |
| --- | --- | --- |
| x.tama.keep_wall | -40.2 | -39.5 |
| arts_level_sum | 1 | 1.05 |
| guard_life_low | 6.06 | 6.18 |
| x.umr.key_high_level | 4.95 | 4.86 |
| guard_scarce | 4.05 | 4.13 |
| x.aiyai.resona_keep | -20.1 | -20.3 |
| x.tama.gekken_search_early | 7.93 | 8.04 |
| act_resona | 25.1 | 24.8 |
| x.umr.keep_trash_user | -40.6 | -40.2 |
| place_beats_front | 2.01 | 2.04 |
| x.aiyai.royal_life | 3 | 2.96 |
| key_sacrifice | 7.82 | 7.91 |
| charge_stop_margin | 2 | 2.03 |
| x.aiyai.furacosta_remove | 29.3 | 29.1 |
| x.umr.hellboros_revive | 19.7 | 19.9 |
