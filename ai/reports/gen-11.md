# 학습 세대 11

- 덱 풀: `AI_*` 5개, 후보 쌍 4개 × 챔피언과 400판, 실패 0판
- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 2000판 **50%**, 구축덱 풀 1000판 50%
- 신뢰 하한(승률 − 1.64×표준오차, 자리 바꾼 쌍 단위): 50%
- 결과: 채택 안 함(신뢰 하한이 50% 이하)

## 후보 쌍 승률(챔피언 상대)

| 쌍 | + | − |
| --- | --- | --- |
| 1 | 46.5% | 48% |
| 2 | 49.3% | 50% |
| 3 | 49.5% | 46.8% |
| 4 | 48% | 47.5% |

## 많이 움직인 값(σ 대비)

| 이름 | 전 | 후 |
| --- | --- | --- |
| x.tama.haniel_full_field | -20.4 | -20.8 |
| place_block_low_life | 6.02 | 6.15 |
| threat_restrict | 5.93 | 5.81 |
| x.tama.haniel_stop_level | 3.05 | 3.11 |
| x.tama.world_end_key | 51.2 | 51.7 |
| keep_next_level | 1.53 | 1.49 |
| guard_scarce | 3.98 | 3.92 |
| x.umr.key_keep_trash_user | -41 | -40.6 |
| x.tama.gekken_not_guard | -10.1 | -10.2 |
| x.tama.gekken_key | 60 | 59.4 |
| x.tama.keep_wall_level | 3 | 3.05 |
| act_signi_level | 2.96 | 3.01 |
| arts_defend | 30.8 | 31.1 |
| lethal_guard | 1.03 | 1.05 |
| arts_idle | -3.03 | -3.07 |
