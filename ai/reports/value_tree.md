# 트리 V(ai-design 3-4c)

- 기록 1개 파일, 상태 912563줄(판 19998개), 검증 89400줄(판 10개 중 1개)
- 나무 2000개(키운 것 2000개), 깊이 5, 학습률 0.05, 잎 최소 300줄, 리지 10, 664초

## 검증 판(학습에 안 쓴 판)의 승패 예측

| V | 로그 손실(동전 0.693) | 제곱 오차 | 정확도 | 턴 1~4 | 턴 5~8 | 턴 9~ |
| --- | --- | --- | --- | --- | --- | --- |
| 트리 | 0.5181 | 0.1699 | 74.6% | 69.7% | 76.0% | 80.6% |
| 선형(value.json) | 0.6202 | 0.2160 | 64.8% | 58.1% | 67.0% | 72.5% |
| 상수(학습 승률) | 0.6921 | 0.2495 | 52.3% | 50.1% | 51.6% | 59.0% |

갈라 보기에 쓸 만한지는 이 표가 아니라 V 진단(`--check-value --value D:/Claude Workspace/WXArchive/WXCore\ai\data\staging\vtree\value_tree.json`)의 「진행 중 쌍」 일치율로 판정한다(ai-design 3-4c).

## 많이 쓴 특징(분할 이득 합)

| 특징 | 몫 |
| --- | --- |
| life_diff | 30.0% |
| my_level | 8.8% |
| opp_level | 5.6% |
| my_arts | 4.8% |
| my_guards | 4.2% |
| opp_life | 3.5% |
| opp_hand | 3.2% |
| opp_deck | 3.1% |
| opp_coins | 3.1% |
| opp_lrig_deck | 3.1% |
| my_life | 2.8% |
| my_open_lanes | 2.7% |
| opp_keys | 2.7% |
| opp_power | 2.5% |
| my_keys | 2.4% |
| my_coins | 2.3% |
| my_turn | 2.2% |
| my_deck | 2.0% |
| turn | 2.0% |
| opp_ena | 1.6% |
| opp_signi | 1.5% |
| my_hand | 1.5% |
| my_power | 1.5% |
| my_ena | 1.2% |
| opp_open_lanes | 1.1% |
