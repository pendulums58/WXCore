# 학습 세대 6

- 덱 풀: `AI_*` 5개, 후보 쌍 4개 × 챔피언과 400판, 실패 0판
- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 2000판 **50%**, 구축덱 풀 1000판 49.7%
- 신뢰 하한(승률 − 1.64×표준오차, 자리 바꾼 쌍 단위): 49.8%
- 결과: 채택 안 함(신뢰 하한이 50% 이하)

## 후보 쌍 승률(챔피언 상대)

| 쌍 | + | − |
| --- | --- | --- |
| 1 | 49.5% | 46.8% |
| 2 | 49.3% | 49.3% |
| 3 | 53.3% | 49.5% |
| 4 | 47.8% | 50.2% |

## 많이 움직인 값(σ 대비)

| 이름 | 전 | 후 |
| --- | --- | --- |
| place_open_front | 4 | 4.18 |
| x.tama.shukurin_search | 20 | 19.5 |
| x.aiyai.royal_extra_attack | 40 | 39.1 |
| x.hanayo.enjin | 60 | 58.7 |
| guard_card | 3 | 3.09 |
| grow_reserve | 1 | 1.05 |
| x.aiyai.royal_life | 3 | 2.92 |
| x.hanayo.mayu_key | 60 | 59 |
| arts_utility | 6 | 6.12 |
| arts_idle | -3 | -3.08 |
| threat_restrict | 6 | 6.12 |
| ena_demand | 4 | 3.91 |
| x.umr.keep_trash_user | -40 | -40.6 |
| place_block_low_life | 6 | 6.11 |
| threat_body | 1 | 0.96 |
