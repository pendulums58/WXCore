# 학습 세대 7

- 덱 풀: `AI_*` 5개, 후보 쌍 4개 × 챔피언과 400판, 실패 0판
- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 2000판 **50.5%**, 구축덱 풀 1000판 50.2%
- 신뢰 하한(승률 − 1.64×표준오차, 자리 바꾼 쌍 단위): 50.2%
- 결과: **채택**

## 후보 쌍 승률(챔피언 상대)

| 쌍 | + | − |
| --- | --- | --- |
| 1 | 49.3% | 52% |
| 2 | 49% | 50% |
| 3 | 50.7% | 46% |
| 4 | 47.5% | 50.7% |

## 많이 움직인 값(σ 대비)

| 이름 | 전 | 후 |
| --- | --- | --- |
| act_signi | 20 | 19.4 |
| act_spell | 12 | 12.3 |
| arts_scarce | 4 | 4.14 |
| grow_reserve | 1 | 1.06 |
| x.aiyai.furacosta_remove | 30 | 29.3 |
| x.aiyai.royal_extra_attack | 40 | 39.1 |
| x.hanayo.gunshot_finish | 200 | 204 |
| x.hanayo.declare_guard_level | 50 | 49 |
| key_sacrifice | 8 | 7.82 |
| place_block | 0 | -0.0355 |
| x.hanayo.guard_level_default | 1 | 0.948 |
| guard_card | 3 | 2.92 |
| x.tama.gekken_not_guard | -10 | -10.2 |
| x.umr.hellboros_revive | 20 | 19.7 |
| x.umr.keep_trash_user | -40 | -40.6 |
