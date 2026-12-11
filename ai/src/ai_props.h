#pragma once
// 카드 속성(설계: docs/ai-design.md 「카드 속성 표」). AI·덱 검사가 실행 중에 카드 텍스트를 문자열로 읽지 않도록,
// 텍스트에서 읽던 성질을 빌드 때 한 번 계산해 카드 DB의 card_props 표에 넣는다(wx_runner --write-card-props).
// 실행 중에는 그 표만 읽는다(wxai_options.props_reader). 오리카처럼 표가 없으면 모두 0이다
#include <cstdint>
#include <functional>
#include <string>

#include "ai_arts.h"

namespace wxai_impl {

// card_props.flags
enum PropFlag : uint32_t {
  kPropOwnTrash = 1u << 0,       // 「あなたのトラッシュ」를 쓰는 카드(덱의 트래시 관련도)
  kPropOppSigni = 1u << 1,       // 「対戦相手のシグニ」에 거는 카드(덱의 제거 관련도)
  kPropDownIgnition = 1u << 2,   // 【起】《ダウン》가 있다(어택보다 능력이 본업)
  kPropRestrictShift = 3,        // 3~7: 그 카드가 거는 제약 종류(Brain의 Restrict 비트를 이만큼 민다)
  kPropRestrictMask = 0x1Fu << 3,
  kPropTeamIcon = 1u << 8,       // 【チーム】·【ドリームチーム】 아이콘(피스, 덱 검사 「팀 피스 1장」)
};

struct CardProps {
  uint32_t flags = 0;
  uint16_t down_cost = 0;   // 능력 줄(설명 번호 slot 16+i)마다 비트 i: 코스트가 《ダウン》인 능력
  uint16_t key_leave = 0;   // 비트 i: 「このキーを場から」가 코스트인 능력
  int8_t mode_score[32]{};  // 설명 번호 slot의 문장을 모드로 고를 때 점수(상대 시그니를 비움 3, 마이너스 2, 그 밖 1의 합)
  ArtsProfile arts;         // 아츠 프로필(상대 시그니에게 무엇을 몇 체)
};

// 빌드 때: ja = 일본어 능력 줄 + 라이프 버스트(줄바꿈으로 이음), desc(slot) = 설명 번호 slot의 일본어 문장(없으면 빈 문자열)
CardProps props_from_text(const std::string& ja, const std::function<std::string(uint32_t slot)>& desc);

// card_props.arts 칸: 아츠 프로필을 짧은 글자로(「M V I|kind,count,minus,level_sum,max_power,min_power|…」)
std::string encode_arts(const ArtsProfile& p);
ArtsProfile decode_arts(const std::string& s);
// card_props.modes 칸: 「slot:점수,…」(0이 아닌 것만)
std::string encode_modes(const int8_t (&score)[32]);
void decode_modes(const std::string& s, int8_t (&score)[32]);

}  // namespace wxai_impl
