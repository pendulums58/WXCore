#pragma once
// 덱 전용 로직(executor, 설계 3-3). ai/executors/<덱>.lua의 on_request(r, s)를 요청마다 부른다.
// 규칙은 정답이 아니라 이름 붙은 가산점이다(s:prefer). 점수 함수의 점수에 더해져 같이 겨루고, 가산점 크기는 학습이 고친다.
// 점수로 나타낼 수 없는 것(순서 정하기 등)만 s:answer로 직접 답한다. AI가 보는 것(뷰)만 본다
#include <cstdint>
#include <functional>
#include <map>
#include <string>
#include <vector>

#include "ai_request.h"
#include "ai_weights.h"
#include "field_model.h"

struct lua_State;

namespace wxai_impl {

// 카드 인쇄 값(executor의 s:card). Brain이 카드 데이터 콜백으로 채운다
struct ExecCard {
  bool known = false;
  uint32_t type = 0;
  uint8_t color = 0;
  int level = 0, power = 0;
  bool guard = false;
};
using CardLookup = std::function<ExecCard(uint32_t cid)>;

struct ExecResult {
  std::map<size_t, double> bonus;  // 선택지 번호 → 가산점
  std::vector<size_t> direct;      // 직접 답(선택지 번호들)
  bool has_direct = false;
};

class Executor {
 public:
  ~Executor();
  // 스크립트를 읽는다. 오류면 false(error에 이유)
  bool load(const std::string& code, const std::string& name, std::string& error);
  bool loaded() const { return L_ != nullptr; }
  // 요청 하나. 스크립트 오류는 error에 남기고 빈 결과
  ExecResult on_request(const wxframe::FieldModel& f, const Request& r, uint8_t me, const Weights& w);
  void set_card_lookup(CardLookup f) { lookup_ = std::move(f); }
  const std::string& last_error() const { return error_; }

 private:
  lua_State* L_ = nullptr;
  CardLookup lookup_;
  std::string name_, error_;
};

}  // namespace wxai_impl
