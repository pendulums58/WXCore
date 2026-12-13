#pragma once
#include <unordered_map>
#include <vector>

#include "common.h"

namespace wx {

// 카드 상태 플래그. 상태는 효과가 아니다(설계: 효과 모델).
enum CardFlag : uint32_t {
  CF_DOWN = 1u << 0,
  CF_FROZEN = 1u << 1,
  CF_INFECTED = 1u << 2,
  CF_CROSS = 1u << 3,
  CF_DRIVE = 1u << 4,
  CF_BLOOD = 1u << 5,  // 血晶武装状態: 장을 떠날 때까지(밑의 카드가 없어져도. 용어집: 血晶武装)
  CF_BLOOD_ARMED = 1u << 5,  // 血晶武装
  CF_SET = 1u << 9,       // 【トラップ】. 조회에서만 나온다
  CF_SEED = 1u << 10,     // 【シード】. 조회에서만 나온다
  CF_MAGICBOX = 1u << 11, // 【マジックボックス】. 조회에서만 나온다
  CF_LAYER = 1u << 13,    // 그 밖의 시그니 존 뒷면 층(3번 이후, 층 번호는 wx_query_layers). 조회에서만 나온다
  CF_ATTACHED = 1u << 8,  // 붙은 카드(아래 카드가 아니다). 조회에서만 나온다
  // 효과로 크러시된 카드: 에나로 갈 때 대신 트래시에 놓고 덱 위 1장을 라이프 클로스에(WD06-009 幻水 シィラ). 내부용
  CF_CRUSH_REFILL = 1u << 6,
  // 覚醒状態: 장에 있는 동안(다른 영역으로 갔다 오거나 뒷면이 되면 풀린다. WXDi-P05-041 FAQ 1)
  CF_AWAKE = 1u << 7,
  CF_AWAKE_EOT = 1u << 12,  // 「ターン終了時まで、それを覚醒状態にする」(WX25-P2-018·079): 엔드 페이즈에 풀린다. 내부용
};

struct Card {
  CardIdx idx = kNoCard;
  Cid cid = 0;
  Cid front = 0;
  uint32_t effect_up_turn = 0;  // 효과로 다운에서 업한 턴(turn_count + 1. 「このターンに効果によってダウン状態からアップしていた」 WX14-070)  // 양면 카드가 뒤집혀 있으면 앞면 cid(루리그 덱으로 돌아가면 앞면으로)
  PlayerId owner = kNoPlayer;
  PlayerId controller = kNoPlayer;
  ObjId oid = kNoObj;
  uint64_t obj_time = 0;  // 지금 객체가 생긴 시각. 인쇄 효과의 타임스탬프로 쓴다
  ZoneId zone = kNoZone;
  ZoneId prev_zone = kNoZone;  // 직전에 있던 존(「正面にあるシグニをバニッシュしたとき」)
  uint32_t prev_flags = 0;  // 직전 존에서의 상태(CF_*). 「アップ状態のこのシグニがバニッシュされたとき」「凍結状態のシグニが場を離れたとき」
  uint32_t prev_loc = 0;  // 직전에 있던 곳(LOCATION_* 비트). 「デッキから場に出た」「場から手札に戻った」
  bool acce = false;       // 【アクセ】로 붙어 있다(host에)
  bool charm = false;      // 【チャーム】으로 붙어 있다
  bool soul = false;       // 【ソウル】로 붙어 있다(루리그. 시그니 1체에 1장, 떠나면 룰 처리 11로 루리그 트래시)
  std::vector<uint32_t> chosen_lrig_types;  // 게임을 시작할 때 고른 루리그 타입(WD22-013). 비어 있으면 인쇄된 타입
  bool prev_acce = false;  // 장을 떠날 때 アクセされていた(「このシグニがアクセされていた場合」)
  bool prev_charm = false;     // 직전에 【チャーム】이었다(「【チャーム】が場からトラッシュに置かれたとき」)
  bool prev_acce_card = false; // 직전에 【アクセ】로 붙어 있었다(「あなたの【アクセ】１枚がトラッシュに置かれたとき」, WXEX2-19)
  bool prev_infected = false;  // 장을 떠날 때 감염 상태였다(「感染状態のシグニをバニッシュしたとき」)
  bool prev_cross = false;     // 장을 떠날 때 크로스 상태였다(「クロス状態のシグニ１体が場を離れたとき」)
  bool prev_charmed = false;   // 장을 떠날 때 【チャーム】이 붙어 있었다(「【チャーム】が付いているシグニ１体がバニッシュされたとき」, WXK11-041)
  int32_t prev_power = 0;      // 장을 떠나기 직전의 파워(「そのシグニよりパワーの低い」, WXK11-048 FAQ 1)
  uint32_t enter_turn = 0;     // 장에 나온 턴 + 1(「このターンに場に出た」)
  uint8_t enter_by = 0xFF;     // 장에 나오게 한 효과의 플레이어(효과가 아니면 0xFF. 「あなたの効果によって場に出ていた」 WX24-P2-064)
  uint32_t discard_turn = 0;   // 패에서 버려진 턴 + 1(「このターンに手札から捨てた」). 다른 이동이면 0
  uint32_t check_turn = 0, check_order = 0;  // 크러시로 체크 존에 놓인 턴 + 1과 그 턴의 몇 번째(「このターン、１枚目と２枚目にチェックゾーンに置かれたライフクロス」 WXDi-P12-036)
  bool face_up = false;
  uint8_t known_by = 0;  // bit p: 플레이어 p가 이 카드가 뭔지 안다. 셔플하면 0
  uint32_t flags = 0;
  uint16_t print = 1;  // 판본(prints.idx). 덱에서 정한다. 화면용이라 룰과 무관하다

  std::vector<CardIdx> under;     // 아래 카드(순서 있음, back()이 맨 위 바로 아래)
  std::vector<CardIdx> attached;  // 붙은 카드(악세·참·소울)
  CardIdx host = kNoCard;         // 이 카드가 아래/붙은 카드일 때 주인 카드
  ObjId prev_oid = kNoObj;        // 직전 객체 번호(새 객체가 되기 전)
  // 「このシグニの下にあった」: 주인이 장을 떠날 때 그 아래에 있었다(주인 카드와 그때의 객체 번호)
  CardIdx was_under = kNoCard;
  ObjId was_under_oid = kNoObj;
};

class CardTable {
 public:
  CardIdx create(Cid cid, PlayerId owner);
  Card& get(CardIdx i) { return cards_[i]; }
  const Card& get(CardIdx i) const { return cards_[i]; }
  size_t size() const { return cards_.size(); }

  // 객체 번호로 찾는다. 이미 새 객체가 된 번호면 nullptr.
  Card* by_oid(ObjId oid);
  // 새 객체 번호를 발급한다. 이전 번호는 끊긴다.
  void renew(CardIdx i);

  // 대전 시계. 객체 생성과 효과 등록이 같은 시계를 쓴다(타임스탬프).
  uint64_t tick() { return ++clock_; }

 private:
  std::vector<Card> cards_;
  std::unordered_map<ObjId, CardIdx> by_oid_;
  ObjId next_oid_ = 1;
  uint64_t clock_ = 0;
};

}  // namespace wx
