# 학습 세대 4

- 덱 풀: `AI_*` 5개, 후보 쌍 4개 × 챔피언과 400판, 실패 0판
- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 2000판 **50%**, 구축덱 풀 1000판 49.7%
- 신뢰 하한(승률 − 1.64×표준오차, 자리 바꾼 쌍 단위): 49.7%
- 결과: 채택 안 함(신뢰 하한이 50% 이하)

## 후보 쌍 승률(챔피언 상대)

| 쌍 | + | − |
| --- | --- | --- |
| 1 | 50.2% | 49.5% |
| 2 | 48.3% | 50.2% |
| 3 | 52.3% | 50% |
| 4 | 50.5% | 48.3% |

## 많이 움직인 값(σ 대비)

| 이름 | 전 | 후 |
| --- | --- | --- |
| x.tama.world_end_key | 50 | 48.9 |
| x.hanayo.declare_guard_level | 50 | 50.8 |
| x.aiyai.resona_keep | -20 | -20.3 |
| grow_reserve | 1 | 1.04 |
| x.tama.gekken_key | 60 | 59.2 |
| x.tama.shukurin_search | 20 | 19.8 |
| act_ability | 5 | 5.08 |
| x.hanayo.guard_level_default | 1 | 0.969 |
| threat_restrict | 6 | 6.08 |
| x.aiyai.hacker_karuta | 20 | 20.2 |
| threat_body | 1 | 0.972 |
| x.tama.gekken_search_early | 8 | 7.91 |
| act_signi_level | 3 | 3.05 |
| act_spell | 12 | 12.1 |
| arts_utility | 6 | 6.07 |
