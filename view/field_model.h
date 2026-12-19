#pragma once
// 장 모델(YGOPro의 ClientField에 해당). 한 뷰가 받은 메시지로 장을 재구성한다.
// 코어가 없는 게스트도 같은 모델로 그린다. 메시지만으로는 모르는 값(효과가 반영된 파워·레벨, 덱 속 순서 등)은
// 코어를 가진 쪽(방장)이 조회해 UPDATE 메시지로 보충한다(EDOPro의 MSG_UPDATE_DATA와 같은 역할).
#include <cstdint>
#include <map>
#include <string>
#include <vector>

#include "wx_api.h"

namespace wxframe {

// 프레임이 만드는 메시지(코어 메시지와 같은 틀: u32 크기 + u16 종류 + 본문). 코어 번호와 겹치지 않게 0x8000부터
constexpr uint16_t kMsgUpdate = 0x8001;

struct ZoneMeta {
  uint16_t id = 0;
  uint8_t owner = 0;
  uint8_t kind = 0;         // 존 종류(코어 ZoneKind)
  uint16_t front = 0xFFFF;  // 정면 존. 없으면 0xFFFF
  bool absent = false;      // 효과로 지워진 존(용어집: 消す)
  std::string name;
};

class FieldModel {
 public:
  void reset();  // 존 정보까지 지운다(MSG_RESET 뒤 처음부터 다시 오는 메시지로 다시 만든다)
  // 메시지 하나(size 필드부터). 모르는 종류는 무시한다
  void apply(const uint8_t* m, size_t len);

  const std::vector<ZoneMeta>& zones() const { return zones_; }
  const wx_card_info* card(uint32_t handle) const;
  // 부여된 능력(「…を得る」). 인쇄 능력은 없다
  const std::vector<wx_granted_info>& granted(uint32_t handle) const;
  // 3.46: 그 존에 걸린 효과(「シグニゾーン１つを指定する」)
  const std::vector<wx_granted_info>& zone_effects(uint16_t z) const;
  // 지금 클래스·루리그 타입·능력 상실(wx_query_card_state). 받은 적이 없으면 nullptr(예전 방장 등)
  const wx_card_state* state(uint32_t handle) const;
  const std::vector<uint32_t>& zone(uint16_t z) const;
  // host의 붙은 카드(attached) 또는 아래 카드(놓인 순서대로)
  static constexpr uint32_t kAttachedFlag = 256, kSetFlag = 512, kSeedFlag = 1024, kMagicBoxFlag = 2048, kLayerFlag = 8192;
  static constexpr uint32_t kDerivedFlags = 8 | 16;  // 크로스·ドライブ状態: 코어가 물을 때 계산해서 넣는 비트(MSG_FLAGS에는 없다)
  uint32_t trap(uint16_t z) const;  // 【トラップ】 handle. 없으면 0
  uint32_t seed(uint16_t z) const;  // 【シード】 handle. 없으면 0
  uint32_t magicbox(uint16_t z) const;  // 【マジックボックス】 handle. 없으면 0
  // 그 밖의 뒷면 층(3번 이후: 효과로 뒷면이 된 카드·오리카 층) (층 번호, handle). 층 번호 순
  std::vector<std::pair<uint32_t, uint32_t>> layers(uint16_t z) const;
  std::vector<uint32_t> hosted(uint32_t host, bool attached) const;
  // 존 표식 비트: 1 【ゲート】, 2 【ウィルス】
  uint8_t markers(uint16_t z) const { return z < markers_.size() ? markers_[z] : 0; }
  bool gate(uint16_t z) const { return markers(z) & 1; }
  bool virus(uint16_t z) const { return markers(z) & 2; }
  bool hastur(uint16_t z) const { return markers(z) & 4; }
  const wx_game_info& game() const { return game_; }
  const wx_player_info& player(int p) const { return players_[p & 1]; }
  // 그 플레이어가 이 대전에서 한 번이라도 쓴 시스템(쓰기 전에는 장에 칸·표시를 만들지 않는다)
  static constexpr uint8_t kUsedBeat = 1, kUsedSubscribers = 2, kUsedCheer = 4, kUsedLrigFaceDown = 8;
  bool used(int p, uint8_t bit) const { return used_[p & 1] & bit; }
  // 【シグニバリア】(k 0)·【ルリグバリア】(k 1) 개수(MSG_BARRIER, API 3.10. 온라인 모델 비교에는 넣지 않는다)
  uint32_t barrier(int p, int k) const { return k >= 0 && k <= 2 ? barriers_[p & 1][k] : 0; }
  // 絆を獲得したカード名 cid(MSG_BOND, API 3.24. 얻은 순서. 온라인 모델 비교에는 넣지 않는다)
  const std::vector<uint32_t>& bonds(int p) const { return bonds_[p & 1]; }

  // 방장 쪽: 코어를 조회해 모델과 다른 것만 담은 UPDATE 메시지를 만든다. 다른 게 없으면 빈 벡터.
  // zone_fixes에는 메시지만으로 재구성한 존 내용이 틀려 고친 존 번호가 들어간다(검사용)
  std::vector<uint8_t> make_update(wx_duel* duel, uint8_t view, std::vector<uint16_t>* zone_fixes = nullptr) const;

 private:
  void remove_handle(uint32_t h);
  void parse_update(const uint8_t* p, size_t n);
  void mark_used();

  std::vector<ZoneMeta> zones_;
  std::vector<std::vector<uint32_t>> zone_cards_;
  std::vector<uint8_t> markers_;
  std::map<uint32_t, wx_card_info> cards_;
  std::map<uint32_t, uint32_t> layer_no_;  // MSG_MOVE kind 7로 온 뒷면 층 카드의 층 번호
  std::map<uint32_t, std::vector<wx_granted_info>> granted_;
  std::map<uint32_t, wx_card_state> states_;
  std::map<uint16_t, std::vector<wx_granted_info>> zone_fx_;
  wx_game_info game_{};
  wx_player_info players_[2]{};
  uint8_t used_[2]{};
  uint32_t barriers_[2][3]{};
  std::vector<uint32_t> bonds_[2];
};

}  // namespace wxframe
