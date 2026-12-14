#pragma once
// 리플레이 파일(설계: 리플레이 = 덱 + 시드 + 응답 기록, 재생할 때 코어를 다시 돌린다). 프레임이 쓰고 프레임·러너가 읽는다
#include <cstdint>
#include <string>
#include <vector>

namespace wxtest {

struct ReplayStep {
  bool cancel = false;           // 확정 전 취소(wx_cancel)
  std::vector<uint32_t> picks;   // 응답(wx_set_response)
  int surrender = -1;            // 0·1이면 그 플레이어의 항복·시간 초과·끊김(wx_surrender), reason은 WX_WIN_*
  uint32_t reason = 0;
};

struct Replay {
  int version = 1;
  std::string app_version;       // 만든 클라이언트
  uint32_t api = 0;              // 만든 코어의 wx_api_version()
  std::string date;              // 「2026-12-06 21:30」
  uint64_t seed = 0;
  uint32_t flags = 0;            // wx_duel_options.flags(연습 모드면 테스트 모드)
  struct Side {
    std::string name;            // 플레이어(온라인 이름, AI면 「AI」)
    std::string deck;            // 덱 이름
    // 코어에 넘긴 순서 그대로(섞기 전 순서가 결과를 정한다)
    std::vector<uint32_t> main, main_prints, lrig, lrig_prints;
  } side[2];
  std::vector<ReplayStep> steps;
  int winner = -1;               // 0·1, 끝나지 않았으면 -1
};

bool save_replay(const std::string& path, const Replay& r, std::string& error);
bool load_replay(const std::string& path, Replay& r, std::string& error);
// 파일 내용 그대로의 문자열(온라인에서 대전이 끝나면 방장이 모두에게 보낸다)
std::string replay_to_text(const Replay& r);
bool parse_replay(const std::string& text, Replay& r, std::string& error);
// 데이터 폴더의 replays/(없으면 만든다)
std::string replay_dir();

}  // namespace wxtest
