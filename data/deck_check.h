#pragma once
// 덱 검증. 포맷마다 Lua 스크립트(formats/<format>.lua) 하나로 짠다(설계: 포맷과 덱 검증).
// 스크립트는 formats/common.lua의 공통 검사(장 수·같은 이름·시작 루리그 등)를 쓰고 포맷만의 카드 범위를 더한다.
#include <string>
#include <utility>
#include <vector>

#include "card_db.h"

namespace wxtest {

struct DeckCheck {
  bool ok = false;                    // 스크립트가 돌았고 문제가 없다
  std::vector<std::string> problems;  // 사람이 읽는 문제 목록
  std::string error;                  // 스크립트를 못 돌렸으면 이유
};

// 繭の部屋(금지·제한) 목록 하나(docs/mayu-room.md). 카드는 cid로 적고 검사할 때 같은 이름(name_key)으로 바꾼다
struct MayuFormat {
  std::vector<wx::Cid> banned;
  std::vector<std::pair<wx::Cid, int>> limit;
  std::vector<std::pair<wx::Cid, wx::Cid>> exclusive;
};
struct MayuList {
  std::string id, name, date, base, file;  // file: 「<시행일>_<출처>.json」
  std::vector<std::pair<std::string, MayuFormat>> formats;  // 포맷 이름(diva·key·allstar) → 칸. base를 펼친 뒤
  bool official() const;
};

// data_dirs의 lflist/*.json을 모두 읽는다(같은 id는 뒤 폴더가 덮는다, base를 펼친다). 날짜가 늦은 순.
// 읽은 것은 기억한다. shortcut: 저장소를 다시 받아도 다시 켜야 새 목록을 본다
const std::vector<MayuList>& mayu_lists(std::vector<std::string>* warnings = nullptr);
// 출처가 official인 것 중 가장 최근(없으면 nullptr). 방·에디터의 기본값
const MayuList* default_mayu_list();
// 목록 파일 하나 읽기(base는 펼치지 않는다). 케이스용
bool parse_mayu_list(const std::string& text, MayuList& out, std::string& err);
// base를 펼친 목록들(같은 id는 뒤가 이긴다). 순환·없는 base는 warnings에
std::vector<MayuList> resolve_mayu_lists(std::vector<MayuList> raw, std::vector<std::string>& warnings);

// deck.format이 비었거나 스크립트가 없으면 error가 찬다. mayu가 있으면 그 목록의 deck.format 칸도 검사한다
DeckCheck check_deck(CardDb& db, const DeckFile& deck, const MayuList* mayu = nullptr);

}  // namespace wxtest
