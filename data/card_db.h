#pragma once
// 카드 DB(최상단 wixoss.db 등)와 덱 파일(decks/*.json)을 읽는다. 러너 쪽 코드다.
// 코어는 파일을 직접 열지 않으므로 여기서 읽은 것을 콜백으로 넘긴다.
#include <filesystem>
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
  std::string name;      // 표시 이름(표시 언어의 이름이 있으면 그것)
  std::string name_ja;   // 일본어 이름(검색용. 언어별 DB면 lang/ja/의 일본어판에서, 오리카는 비어 있을 수 있다)
  std::vector<std::string> classes;  // 표시용 이름: 시그니 클래스(「精像：悪魔」)와 루리그 타입
  std::vector<uint32_t> lrig_types;  // 루리그 타입 ID
  std::vector<std::string> signi_classes;  // 시그니 클래스 표시 이름만(검색 필터)
  std::vector<uint32_t> limit_cond;  // 한정 조건(루리그 타입 ID). 비면 한정 없음
  std::vector<uint32_t> setcodes;    // 카드군(!setname ID, 예: 디소나). 검색 필터용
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
  // 표시 언어("ko"·"ja"·"en"). 열기 전에 정한다. ko가 아니면 DB 대신 같은 폴더의 lang/<언어>/<같은 이름>(있으면)을 열고, 텍스트·클래스 이름도 그 언어를 먼저
  // (영어판 DB는 번역이 없는 카드의 일본어 텍스트도 들고 있다)
  void set_language(const std::string& lang) { lang_ = lang == "ja" || lang == "en" ? lang : "ko"; }
  const std::string& language() const { return lang_; }
  const std::vector<std::string>& paths() const { return paths_; }
  const std::string& error() const { return error_; }

  bool read(wx::Cid cid, wx::CardData& out);
  std::string name_of(wx::Cid cid);  // 표시 이름(text_of(cid).name, 보고서용)
  // 표시용 텍스트. 표시 언어가 있으면 그것, 없으면 다른 언어
  struct Text {
    std::string name, ability, life_burst;
  };
  Text text_of(wx::Cid cid);
  // 효과 설명 번호(desc = cid × 32 + slot) → 문장. 표시 언어가 있으면 그것. 없으면 빈 문자열(설계: 효과 설명 문자열)
  std::string desc_text(uint32_t desc);
  // 카드 속성(card_props 표: 빌드 때 계산한 AI·덱 검사용 비트). 실행 중에는 카드 텍스트를 문자열로 검사하지 않는다.
  // 표나 그 카드의 줄이 없으면(오리카 등) 모두 0
  struct Props {
    uint32_t flags = 0;  // 비트는 ai/src/ai_props.h(PropFlag)와 같다. 8 = 팀 아이콘
    uint16_t down_cost = 0, key_leave = 0;
    int8_t mode_score[32]{};
    std::string arts;
  };
  static constexpr uint32_t kPropTeamIcon = 1u << 8;
  const Props& props(wx::Cid cid);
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
  // 열린 DB의 카드 이름·읽기·문장(strings)과 클래스 이름을 모두 이은 것. 화면 글꼴이 어떤 글자를 담을지 정하는 데 쓴다
  std::string all_text();
  // 같은 이름(name_key)의 카드 중 bits 포맷 아이콘이 붙은 인쇄본이 있는가(포맷 FAQ: 「同名のカードであれば、以前のカードも使用できます」)
  bool name_has_format(wx::Cid name_key, uint32_t bits);

  // ── 클래스·루리그 타입·카드군 이름: DB가 있는 폴더의 lang/ja·ko/strings.conf(!sys·!race·!lrig·!setname)를 연 순서대로 합친다 ──
  enum ClassKind { kClassSys = 0, kClassRace = 1, kClassLrig = 2, kClassSet = 3 };
  uint32_t class_id(int kind, const std::string& ja) const;  // 없으면 0
  // 「精像：悪魔」·「精元」 → 코드(wx::class_code). 모르는 이름이면 false
  bool parse_class(const std::string& name, uint32_t& code) const;
  std::string class_name(uint32_t code, bool ja = false) const;  // 「정상：악마」(한국어 이름이 없거나 ja·표시 언어 ja면 「精像：悪魔」)
  std::string lrig_type_name(uint32_t id) const;
  // 스크립트 콜백용(script/ 폴더의 파일, read_script_file)
  bool read_script(const std::string& name, std::string& code) const;
  // 이름 충돌(같은 ID에 다른 ja 이름). 뒤에 읽은 폴더의 것은 무시했다
  const std::vector<std::string>& warnings() const { return warnings_; }
  // 이름이 있는 (kind 0 系統·1 種族·2 루리그 타입·3 카드군, ID). constant.lua 검사용
  std::vector<std::pair<int, uint32_t>> class_keys() const {
    std::vector<std::pair<int, uint32_t>> out;
    for (const auto& [key, n] : class_names_) out.push_back(key);
    return out;
  }

 private:
  void load_strings(const std::string& dir);
  static std::map<wx::Cid, std::pair<std::string, std::string>> read_ja_names(const std::string& path);
  struct ClassName {
    std::string ja, tr;  // tr: 표시 언어(ko·en)의 이름. 없으면 ja
  };
  std::map<std::pair<int, uint32_t>, ClassName> class_names_;
  std::map<std::pair<int, std::string>, uint32_t> class_ids_;  // (kind, ja) → id
  std::vector<std::string> string_dirs_;  // strings.conf를 읽은 폴더
  std::vector<std::string> warnings_;
  std::vector<uint32_t> fill_ids_[4];
  std::vector<sqlite3*> dbs_;  // 우선순위 낮은 것부터
  std::vector<std::string> paths_;
  std::string error_;
  std::string lang_ = "ko";
  std::map<wx::Cid, wx::CardData> cache_;
  std::map<wx::Cid, Text> text_cache_;
  std::map<wx::Cid, Props> props_cache_;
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
// 파일 내용 전체. 없거나 못 열면 빈 문자열
std::string read_file(const std::filesystem::path& path);

}  // namespace wxtest
