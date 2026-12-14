#pragma once
// 판단(A2 점수 함수 v0). 요청마다 첫 응답을 고른다. 고를 수 없으면 false(무작위로 넘긴다)
#include <cstdint>
#include <map>
#include <string>
#include <tuple>
#include <vector>

#include "ai_arts.h"
#include "ai_props.h"
#include "wx_ai.h"
#include "ai_executor.h"
#include "ai_model.h"
#include "ai_request.h"
#include "ai_rng.h"
#include "ai_weights.h"
#include "field_model.h"
#include "wx_api.h"

namespace wxai_impl {

// 카드 인쇄 값(카드 데이터 콜백에서 복사)
struct CardStatic {
  bool known = false;
  uint32_t type = 0;
  uint8_t color = 0;
  int32_t level = 0, limit = 0, power = 0;
  std::vector<uint8_t> cost;  // 에나 코스트: 색 비트 묶음 하나가 1개. 0x3F = 아무 색(《無》)
  bool guard = false, life_burst = false;
  std::vector<uint32_t> lrig_types;
};

class Brain {
 public:
  using PropsReader = const wxai_card_props* (*)(void* user, uint32_t cid);
  void setup(uint8_t me, wx_card_reader reader, PropsReader props_fn, void* user, const std::vector<uint32_t>& deck,
             const char* weights_json);
  bool enabled() const { return reader_ != nullptr; }
  // 덱 전용 로직. 오류면 false(error)
  bool set_executor(const std::string& code, const std::string& name, std::string& error) {
    exec_.set_card_lookup([this](uint32_t cid) {
      const CardStatic& s = card_static(cid);
      ExecCard k;
      k.known = s.known;
      k.type = s.type;
      k.color = s.color;
      k.level = s.level;
      k.power = s.power;
      k.guard = s.guard;
      return k;
    });
    return exec_.load(code, name, error);
  }
  const std::string& executor_error() const { return exec_.last_error(); }
  bool choose(const wxframe::FieldModel& f, const Request& r, Rng& rng, std::vector<uint32_t>& out);
  bool choose_base(const Request& r, std::vector<uint32_t>& out);
  // 신경망 정책 위의 가드(사용자 관전 2026-12-14): 헛쓰는 행동을 가리고(blocked[i] = 1), 시그니를 낼 빈 칸은 정면 상황으로 다시 고른다
  void guard_mask(const wxframe::FieldModel& f, const Request& r, std::vector<uint8_t>& blocked);
  void set_guard(bool on) { guard_ = on; }
  size_t better_zone(const wxframe::FieldModel& f, const Request& r, size_t i);
  double bonus(size_t i) const {
    auto it = bonus_.find(i);
    return it == bonus_.end() ? 0 : it->second;
  }
  // 고른 행동이 거부되거나 취소되면 이 턴에는 다시 고르지 않는다(같은 행동을 되풀이하지 않게)
  void on_failed(const Request& r);
  // 판단 보기: 마지막 choose의 선택지별 점수 나눔(행동 고르기·카드 고르기). executor가 직접 답했으면 고른 것만 direct
  struct Explain {
    uint32_t option = 0;  // 선택지 번호
    bool picked = false, direct = false;
    double rule = 0, table = 0, combo = 0, model = 0, exec = 0, total = 0;
  };
  const std::vector<Explain>& explain() const { return explain_; }
  // 케이스용: 지금 판에서 상대 카드의 위협, 내 센터 루리그의 유효 리미트(효과 반영)
  double debug_threat(const wxframe::FieldModel& f, uint32_t handle) {
    f_ = &f;
    return threat(handle);
  }
  const ArtsProfile& profile(uint32_t cid);
  // 판 특징(판 평가 함수 V의 입력, 설계 3-4b). 그 자리에서 보이는 것만, 대략 0~1로 맞춘다
  static constexpr size_t kFeatures = 26;
  static const char* feature_name(size_t i);
  void features(const wxframe::FieldModel& f, float* out);
  // 밸류 학습 기록: 마지막으로 고른 행동(읽으면 비운다)
  struct Pick {
    bool set = false;
    uint8_t kind = 0;
    uint32_t cid = 0;
  };
  Pick take_pick() {
    const Pick p = pick_;
    pick_ = {};
    return p;
  }
  // 카드 점수표(설계 3-4b, A5e): {"cells": {"cid.kind.상황": [횟수, V 상승 합], ...}, "shrink": k}
  // "baseline": "end"면 칸 값이 끝내기 갈래 대비 이득이라 같은 종류 평균을 빼지 않는다(A5j)
  // 연계 칸(A5f)은 같은 cells 안에 "x직전cid.직전kind.cid.kind": [횟수, 나머지 이득 합]
  void set_card_values(const std::string& json);
  // 갈라 보기: AI가 고른 행동 대신 다른 행동을 냈을 때 「이 턴의 직전 행동」을 그것으로 바꾼다
  void override_pick(uint8_t kind, uint32_t cid);
  // 상황 = 턴 구간(1~4, 5~8, 9~) × 내 턴인가
  // 카드 고르기 칸의 종류(A5i): SELECT_CARDS에서 그 선택지 카드를 고르는 것. 32 + 힌트(내 카드), 96 + 힌트(상대 카드).
  // 배우지 않는 요청(그로우·에나 지불·어택·가드·순서 등)이나 모르는 카드면 0
  // 행동 태그(ai/data/action_tags.json)로 그 고르기가 하는 일을 알면 128 + 태그(내 카드), 192 + 태그(상대 카드)
  uint8_t pick_kind(const wxframe::FieldModel& f, const Request& r, size_t i) const;
  uint8_t pick_hint_kind(const wxframe::FieldModel& f, const Request& r, size_t i) const;  // 태그를 보지 않은 종류(32/96 + 힌트)
  // 행동 태그 표: {"picks": {"desc.힌트.n": {"Banish": 횟수, ...}, ...}} (wx_runner --learn-tags)
  void set_action_tags(const std::string& json);
  // 고르기 특징(A5k): 카드 고르기 선택지 i의 카드를 지금 판과 견준 특징. 고르기 모델은 종류마다 이 특징의 가중치(V 단위)
  static constexpr size_t kPickFeatures = 28;
  static const char* pick_feature_name(size_t i);
  void pick_features(const wxframe::FieldModel& f, const Request& r, size_t i, float* out);
  // 선택지 특징(ai-design 3-6 행동 이득 모델): 행동 고르기·카드 고르기 공통. 머리(고르기인가·종류·힌트·존 점수·남는 에나·이 턴 반복)
  // + 그 카드의 특징(고르기 특징과 같은 28개, 행동이면 카드 점수표 값은 행동 칸)
  static constexpr size_t kOptionHead = 6, kOptionFeatures = kOptionHead + kPickFeatures;
  static const char* option_feature_name(size_t i);
  void option_features(const wxframe::FieldModel& f, const Request& r, size_t i, float* out);
  // 행동 이득 모델(ai-design 3-6). 특징 이름이 지금과 다르면 쓰지 않는다(false)
  bool set_action_model(const std::string& json);
  static int situation(uint32_t turn, bool my_turn) { return (turn <= 4 ? 0 : turn <= 8 ? 1 : 2) * 2 + (my_turn ? 1 : 0); }
  const CardStatic& static_of(uint32_t cid) { return card_static(cid); }  // 신경망 토큰(ai_tokens)
  int effective_limit(const wxframe::FieldModel& f) {
    f_ = &f;
    return center_limit();
  }

 private:
  using ActKey = std::tuple<uint8_t, uint32_t, uint32_t>;  // 행동 종류·카드 cid·효과

  const CardStatic& card_static(uint32_t cid);
  void card_features(const wxframe::FieldModel& f, const wx_card_info* c, double cv, float* out);  // 고르기 특징의 카드 몫
  uint16_t zone_of(uint8_t owner, const char* name);
  std::vector<const wx_card_info*> cards_in(uint8_t owner, const char* name);
  int life(uint8_t p) { return static_cast<int>(cards_in(p, "life_cloth").size()); }
  double value(uint32_t handle);   // 내 카드의 가치(버리거나 에나로 보낼 때 낮은 것부터)
  double threat(uint32_t handle);  // 상대 카드의 위협(배니시 등 대상으로 높은 것부터)
  int grow_reserve();              // 다음 그로우에 남길 에나 수
  int center_limit();              // 내 센터 루리그의 지금 리미트(UPDATE로 받은 효과 반영 값)
  // 킬각: 이번 턴에 상대를 이기려면 더 비워야 할 면 수(0 = 이미 킬각, -1 = 비워도 안 됨). blockers에 막고 있는 상대 시그니
  int faces_needed(std::vector<uint32_t>& blockers);
  // 위기: 이번 상대 어택으로 지려면 막아야 할 어택 수(0 = 안전). attackers에 정면이 빈 상대 시그니
  int stops_needed(std::vector<uint32_t>& attackers);
  double arts_score(const CardStatic& s, uint32_t cid, uint32_t hint);  // 아츠 사용 점수(킬각·위기·아낌)
  int arts_left();
  int ena_need();  // 덱이 쓸 에나: 다음 그로우 코스트와 루리그 덱 아츠 코스트 중 큰 것
  bool choose_mode(const Request& r, std::vector<uint32_t>& out);  // 킬각·위기 계획 중 모드 아츠: 비우거나 막는 모드
  const CardProps& props(uint32_t cid);  // 카드 속성(card_props, 없으면 모두 0)
  // 효과 설명 번호(cid×32+16+줄)의 능력 줄이 mask(down_cost·key_leave)에 든다
  bool line_has(uint32_t cid, uint32_t desc, uint16_t CardProps::*mask);
  double place_score(uint16_t zone, int power, uint32_t cid);  // 시그니를 그 칸에 낼 때(정면 상황)
  bool guard_ = true;  // WXAI_FLAG_NO_GUARD면 false
  bool pointless(const Option& o);  // 지금 쓰면 아무 일도 없는 아츠·스펠·피스(상대 장이 비었는데 상대 시그니에게만 거는 것, 레벨이 안 맞는 그로우 보조)
  bool down_user(uint32_t cid);  // 「《ダウン》」이 코스트인 【起】가 있다(어택보다 능력이 본업)
  bool front_open(uint16_t zone);
  uint32_t restrictions(uint32_t cid);  // 그 카드가 거는 제약 종류(비트)
  double demand(uint8_t color) const;   // 그 색(비트들)에 대한 내 덱의 에나 수요 비율
  double charge_score(uint32_t handle) { return hand_value(handle) - w_["charge_demand"] * demand(color_of(handle)); }
  // 패에 남길 가치: value에 「낼 수 있는 시점」을 더한다(지금 낼 수 있음 > 다음 그로우 뒤 > 그보다 높은 레벨은 깎음).
  // 에나 차지·패 버리기에 쓴다(사용자 관전: 초반에 Lv4를 남기고 Lv1을 차지해 장을 못 채웠다)
  double hand_value(uint32_t handle);
  uint8_t color_of(uint32_t handle) {
    const wx_card_info* c = f_->card(handle);
    return c ? c->color : 0;
  }

  bool action(const Request& r, std::vector<uint32_t>& out);
  bool pay_ena(const Request& r, std::vector<uint32_t>& out);
  bool start_lrig(const Request& r, std::vector<uint32_t>& out);
  bool attack_signi(const Request& r, std::vector<uint32_t>& out);
  bool guard(const Request& r, std::vector<uint32_t>& out);
  void pick_by(const Request& r, bool high, double (Brain::*score)(uint32_t), uint32_t k, std::vector<uint32_t>& out);
  void pick_targets(const Request& r, std::vector<uint32_t>& out);

  uint8_t me_ = 0;
  wx_card_reader reader_ = nullptr;
  PropsReader props_reader_ = nullptr;
  void* user_ = nullptr;
  Weights w_;
  double demand_[5]{};    // 색 비트 0~4(白赤青緑黒)마다 수요 비율
  double relevance_[8]{};  // 제약 종류마다 내 덱과의 관련도(0~1)
  std::map<uint32_t, CardProps> props_;
  Executor exec_;
  std::map<size_t, double> bonus_;  // 이번 요청의 executor 가산점(선택지 번호)
  std::vector<Explain> explain_;    // 마지막 choose의 점수 나눔
  TreeModel model_;                 // 행동 이득 모델
  double model_w_ = 0;              // 이번 요청에 모델을 얹는 크기(가중치 action_model, 모델이 없거나 안 쓰는 요청이면 0)
  std::vector<float> model_x_;      // 이번 요청의 판 특징 + 선택지 특징 자리
  double model_value(const Request& r, size_t i);  // 이번 요청의 i번 선택지 예측 이득(판 특징은 model_x_에 미리)
  // 킬각·위기로 아츠를 고른 턴과 그때 노린 상대 시그니(대상 고르기에서 먼저)
  uint32_t plan_turn_ = 0xFFFFFFFF;
  std::vector<uint32_t> plan_targets_;
  const wxframe::FieldModel* f_ = nullptr;
  Rng* rng_ = nullptr;
  std::map<uint32_t, CardStatic> cards_;
  uint32_t turn_ = 0xFFFFFFFF;
  std::map<ActKey, int> used_;     // 이 턴에 고른 행동 횟수
  std::map<uint64_t, int> trigger_yes_;  // 이 턴에 선택 발동(USE_TRIGGER)에 「예」라고 한 횟수: (cid, 능력 문장)
  std::map<ActKey, bool> failed_;  // 이 턴에 거부·취소된 행동
  ActKey last_{};
  bool last_valid_ = false;
  Pick pick_;
  Pick prev_, prev_before_;  // 이 턴에 내가 마지막으로 고른 행동(끝 제외), 그 직전 값(override_pick용)
  void note_pick();
  std::map<std::pair<uint64_t, uint64_t>, double> combos_;  // ((직전 cid, 종류), (cid, 종류)) → 나머지 이득(축소 보정)
  double combo_value(uint32_t cid, uint8_t kind);
  std::map<uint64_t, double> card_values_;  // (cid, 종류, 상황) → 같은 종류·상황 평균 대비 V 상승(축소 보정)
  double card_value(uint32_t cid, uint8_t kind, uint8_t fallback = 0);  // 칸이 없으면 fallback 종류의 칸
  std::map<uint64_t, uint8_t> action_tags_;  // (desc, 힌트, n) → 태그
  uint32_t placing_ = 0;  // 효과로 장에 낼 카드 handle(「장에 내기」 고르기에서 고른 것). 다음 존 고르기에 쓴다
  // 고르기 모델(카드 점수표의 "pick_model"): 모든 종류 공통 가중치 + 종류마다 더하는 가중치
  std::vector<double> pick_global_;
  std::map<uint8_t, std::vector<double>> pick_kinds_;
  double pick_model_value(const Request& r, size_t i, uint8_t kind, uint8_t fallback = 0);
};

}  // namespace wxai_impl
