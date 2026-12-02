# 학습 세대 8

- 덱 풀: `AI_*` 5개, 후보 쌍 4개 × 챔피언과 400판, 실패 0판
- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 2000판 **50.4%**, 구축덱 풀 1000판 49.9%
- 신뢰 하한(승률 − 1.64×표준오차, 자리 바꾼 쌍 단위): 49.5%
- 결과: 채택 안 함(신뢰 하한이 50% 이하)

## 후보 쌍 승률(챔피언 상대)

| 쌍 | + | − |
| --- | --- | --- |
| 1 | 50% | 45% |
| 2 | 49.5% | 48% |
| 3 | 51% | 51.3% |
| 4 | 54.8% | 45.5% |

## 많이 움직인 값(σ 대비)

| 이름 | 전 | 후 |
| --- | --- | --- |
| grow_reserve | 1.06 | 1.21 |
| key_sacrifice | 7.82 | 7.41 |
| x.tama.gekken_key | 60.2 | 58.1 |
| x.tama.gekken_search_early | 7.93 | 8.27 |
| x.aiyai.royal_extra_attack | 39.1 | 37.8 |
| x.aiyai.royal_life | 3 | 3.16 |
| x.aiyai.furacosta_shield | 24.9 | 25.7 |
| place_beats_front | 2.01 | 1.89 |
| charge_demand | 1.96 | 1.86 |
| x.hanayo.enjin | 59.3 | 60.9 |
| lethal_guard | 1.03 | 0.953 |
| x.umr.hellboros_revive | 19.7 | 19.2 |
| x.aiyai.swingride | 59.8 | 61.1 |
| x.hanayo.gunshot_finish | 204 | 208 |
| guard_life_low | 6.06 | 5.89 |
