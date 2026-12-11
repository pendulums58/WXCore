#pragma once
// 카드 DB(최상단 wixoss.db 등)와 덱 파일(decks/*.json)을 읽는다. 러너 쪽 코드다.
// 코어는 파일을 직접 열지 않으므로 여기서 읽은 것을 콜백으로 넘긴다.
#include <map>
#include <memory>
#include <string>
#include <tuple>
#include <vector>

#include "carddata.h"
#include "wx_api.h"

struct sqlite3;

namespace wxtest {

// prints.formats 비트(포맷 아이콘)
constexpr uint32_t kFormatKey = 1;
constexpr uint32_t kFormatDiva = 2;

// 덱 에디터 검색용 카드 한 줄. 토큰·코인·크래프트처럼 덱에 넣을 수 없는 카드는 목록에 없다
struct CardEntry {
  wx::Cid cid = 0;
  wx::Cid alias = 0;
  uint32_t type = 0;  // wx::CardType 비트
  uint8_t color = 0;
  int level = 0, limit = 0, power = 0;
  bool life_burst = false;
  uint32_t formats = 0;  // 인쇄본들의 포맷 아이콘 합
  std::string name;      // 표시 이름(한국어가 있으면 한국어)
  std::string name_ja;   // 일본어 이름(오리카는 비어 있을 수 있다)
  std::vector<std::string> classes;  // 표시용 이름: 시그니 클래스(「精像：悪魔」)와 루리그 타입
  std::vector<uint32_t> lrig_types;  // 루리그 타입 ID
  std::vector<std::string> signi_classes;  // 시그니 클래스 표시 이름만(검색 필터)
  std::vector<uint32_t> limit_cond;  // 한정 조건(루리그 타입 ID). 비면 한정 없음
  int cost = 0;          // 에나 코스트 합계(사용 코스트·그로우 코스트, 《無》 포함)
  bool guard = false;    // 【ガード】
  bool no_ability = false;  // 능력 줄도 라이프 버스트도 없다(스크립트 없이 쓸 수 있다)
  uint32_t timing = 0;   // 사용 타이밍 비트(TIMING_MAIN·ATTACK·CUTIN)
  std::string search;  // 이름·읽기·카드 번호·클래스·텍스트를 이은 것(ASCII는 소문자)
  // 「같은 이름」 판정 키: alias가 있으면 alias, 없으면 자기 cid(이름 문자열은 오리카에 없을 수 있다)
  wx::Cid name_key() const { return alias ? alias : cid; }
};

class CardDb {
 public:
  CardDb() = default;
  ~CardDb();
  CardDb(const CardDb&) = delete;
  CardDb& operator=(const CardDb&) = delete;

  // DB 하나를 읽기 전용으로 더한다. 나중에 연 DB가 같은 cid를 덮는다. 실패하면 false, error()에 이유
  bool open(const std::string& path);
  // 데이터 폴더(data_dirs 순서)의 *.db를 모두 연다. 연 개수
  int open_all();
  void close_all();  // 다시 열기 전에(저장소가 갱신됐을 때)
  bool is_open() const { return !dbs_.empty(); }
  const std::vector<std::string>& paths() const { return paths_; }
  const std::string& error() const { return error_; }

  bool read(wx::Cid cid, wx::CardData& out);
  std::string name_of(wx::Cid cid);  // 일본어 이름
  // 표시용 텍스트. 한국어가 있으면 한국어, 없으면 일본어
  struct Text {
    std::string name, ability, life_burst;
  };
  Text text_of(wx::Cid cid);
  // 효과 설명 번호(desc = cid × 32 + slot) → 문장. 한국어가 있으면 한국어. 없으면 빈 문자열(설계: 효과 설명 문자열)
  std::string desc_text(uint32_t desc);
  // 같은 번호의 일본어 문장(AI가 모드 문장을 읽는다). 없으면 빈 문자열
  const std::string& desc_ja(uint32_t desc);
  // 일본어 능력 줄 + 라이프 버스트(줄바꿈으로 잇는다). AI가 능력 종류를 읽는다. 없으면 빈 문자열
  const std::string& ability_ja(wx::Cid cid);
  // C API 콜백용. 문자열 포인터는 다음 호출 전까지 유효하다
  bool fill(wx::Cid cid, wx_card_data* out);
  // 덱에 넣을 수 있는 카드 전부(cid 순). 처음 부를 때 읽어 둔다
  const std::vector<CardEntry>& all_cards();
  const CardEntry* entry(wx::Cid cid);
  std::vector<wx::Cid> all_cids();  // DB에 있는 모든 카드
  // 판본(prints) 수. 없으면 0
  int print_count(wx::Cid cid);
  // 양면 카드(cards.back·front. 열이 없는 예전 DB·오리카 DB는 양면 없음). 없으면 0
  wx::Cid back_of(wx::Cid cid);   // 앞면 → 뒷면
  wx::Cid front_of(wx::Cid cid);  // 뒷면 → 앞면(뒷면은 덱·에디터 목록에 넣지 않는다)
  // 같은 이름(name_key)의 카드 중 bits 포맷 아이콘이 붙은 인쇄본이 있는가(포맷 FAQ: 「同名のカードであれば、以前のカードも使用できます」)
  bool name_has_format(wx::Cid name_key, uint32_t bits);

  // ── 클래스·루리그 타입(classes 표: 연 DB들을 순서대로 합친다) ──
  enum ClassKind { kClassSys = 0, kClassRace = 1, kClassLrig = 2, kClassSet = 3 };
  uint32_t class_id(int kind, const std::string& ja) const;  // 없으면 0
  // 「精像：悪魔」·「精元」 → 코드(wx::class_code). 모르는 이름이면 false
  bool parse_class(const std::string& name, uint32_t& code) const;
  std::string class_name(uint32_t code, bool ja = false) const;  // 「정상：악마」(한국어 이름이 없거나 ja면 「精像：悪魔」)
  std::string lrig_type_name(uint32_t id) const;
  // 스크립트 콜백용(script/ 폴더의 파일, read_script_file)
  bool read_script(const std::string& name, std::string& code) const;
  // 클래스 표 충돌(같은 ID에 다른 이름, 같은 상수에 다른 ID). 뒤에 연 DB의 것은 무시했다
  const std::vector<std::string>& warnings() const { return warnings_; }
  // classes 표의 상수: (kind 0 SYS_·1 RACE_·2 LRIG_·3 SET_, ID, 상수 뒷부분). constant.lua 검사용
  std::vector<std::tuple<int, uint32_t, std::string>> class_constants() const {
    std::vector<std::tuple<int, uint32_t, std::string>> out;
    for (const auto& [key, n] : class_names_)
      if (!n.konst.empty()) out.emplace_back(key.first, key.second, n.konst);
    return out;
  }

 private:
  void load_classes(sqlite3* db, const std::string& path);
  struct ClassName {
    std::string konst, ja, ko;
  };
  std::map<std::pair<int, uint32_t>, ClassName> class_names_;
  std::map<std::pair<int, std::string>, uint32_t> class_ids_;  // (kind, ja) → id
  std::map<std::pair<int, std::string>, uint32_t> class_consts_;  // (kind, const) → id
  std::vector<std::string> warnings_;
  std::vector<uint32_t> fill_ids_[4];
  std::vector<sqlite3*> dbs_;  // 우선순위 낮은 것부터
  std::vector<std::string> paths_;
  std::string error_;
  std::map<wx::Cid, wx::CardData> cache_;
  std::map<wx::Cid, Text> text_cache_;
  std::map<wx::Cid, std::string> ja_cache_;
  std::map<uint32_t, std::string> desc_ja_cache_;
  std::map<uint32_t, std::string> desc_cache_;
  std::string fill_buf_[3];
  std::vector<CardEntry> all_;
  std::map<wx::Cid, size_t> all_index_;
  std::map<wx::Cid, uint32_t> name_formats_;  // name_key → 같은 이름 카드들의 포맷 아이콘 합
  void load_faces();
  bool faces_loaded_ = false;
  std::map<wx::Cid, wx::Cid> back_, front_;
};

struct DeckFile {
  std::string name, format;
  std::vector<wx::Cid> main, lrig;
  wx::Cid start_center = 0;
  std::vector<wx::Cid> start_assists;
  // 장마다 쓸 판본(prints.idx, 1부터). main·lrig와 같은 자리. 모자라면 1
  std::vector<int> main_idx, lrig_idx;
  int print_of(bool lrig_deck, size_t i) const {
    const auto& v = lrig_deck ? lrig_idx : main_idx;
    return i < v.size() && v[i] > 0 ? v[i] : 1;
  }
};

// decks/*.json을 읽는다({"lrig": [[cid, 장수, idx], ...], ...}). 모르는 cid나 옛 형식(카드 번호)이면 false, error에 이유
bool load_deck(const std::string& path, CardDb& db, DeckFile& out, std::string& error);
// 덱 파일 내용(JSON 문자열)으로. 온라인에서 게스트가 보낸 덱. label은 오류 메시지 앞에 붙는다
bool load_deck_text(const std::string& text, CardDb& db, DeckFile& out, std::string& error, const std::string& label = "덱");
// 덱 파일 내용 그대로(보내기용)
bool read_deck_text(const std::string& path, std::string& text);

// 덱 파일로 저장한다(cid + 판본 idx)
bool save_deck(const std::string& path, const DeckFile& deck, std::string& error);

// 개발용: 공식 카드 번호 → cid(tools/card_nos.json, build_db.py가 만든다). 케이스·도구에서만 쓴다. 없으면 0
wx::Cid card_no_cid(const std::string& card_no);

// 데이터 폴더(레포 루트). 빌드할 때 정한다
std::string data_dir();
// 카드 데이터 폴더: 최상단(공식, YGOPro의 cards.cdb 자리) → repositories/*/(저장소, 자동 업데이트)
// → expansions/(개인 작업물, 하위 폴더는 안 읽는다). 뒤가 우선한다.
// 폴더마다 *.db, script/, formats/, pics/를 둘 수 있다
std::vector<std::string> data_dirs();
// data_dirs의 <sub>/<name> 중 우선순위가 가장 높은 것. 없으면 빈 문자열
std::string find_data_file(const std::string& sub, const std::string& name);
// 스크립트 파일 읽기(<데이터 폴더>/script/c<cid>.lua). 없으면 false
bool read_script_file(const std::string& name, std::string& code);

}  // namespace wxtest
