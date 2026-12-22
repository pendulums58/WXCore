// 언어별 DB와 카드 속성(card_props): 실행 중에는 카드 텍스트를 문자열로 검사하지 않고, 빌드 때 계산한 비트만 읽는다
#include <filesystem>

#include "../../ai/src/ai_props.h"
#include "card_db.h"
#include "test.h"

namespace {

wxtest::CardDb& db() {
  static wxtest::CardDb d;
  if (!d.is_open()) d.open(wxtest::data_dir() + "/wixoss.db");
  return d;
}

}  // namespace

TEST_CASE("card props: 한국어판 DB에도 속성 표가 있고, 팀 피스·《ダウン》 코스트 같은 비트가 들어 있다", "설계: 언어별 DB, 카드 속성 표") {
  // ハーモニー・コール(WXDi-D01-011, cid 4705): 【チーム】 피스
  CHECK(db().props(4705).flags & wxtest::CardDb::kPropTeamIcon);
  // サーバント ＃(cid 305)은 팀 아이콘이 없다
  CHECK(db().props(305).flags == 0 || !(db().props(305).flags & wxtest::CardDb::kPropTeamIcon));
  // 한국어판에는 일본어 텍스트가 없다(화면은 한국어, 일본어는 lang/ja/의 일본어판)
  CHECK(!db().text_of(4705).name.empty());
}

TEST_CASE("card props: 텍스트에서 속성을 읽는 규칙(빌드 도구)", "ai/src/ai_props.h") {
  using namespace wxai_impl;
  const CardProps p = props_from_text("【起】《ダウン》：カードを１枚引く。\n【起】このキーを場からルリグトラッシュに置く：あなたのトラッシュからシグニ１枚を手札に加える。",
                                      [](uint32_t slot) { return slot == 0 ? std::string("対戦相手のシグニ１体をバニッシュする。") : std::string(); });
  CHECK(p.flags & kPropDownIgnition);
  CHECK(p.flags & kPropOwnTrash);
  CHECK(p.down_cost == 1 && p.key_leave == 2);  // 첫 줄은 《ダウン》, 둘째 줄은 키 코스트
  CHECK(p.mode_score[0] == 3);                  // 비움 하나
  // 아츠 프로필은 글자로 바꿨다 되돌려도 같다
  const ArtsProfile a = parse_arts("対戦相手のパワー10000以下のシグニ２体を対象とし、それらをバニッシュする。");
  const ArtsProfile b = decode_arts(encode_arts(a));
  CHECK(b.clauses.size() == 1 && b.clauses[0].count == 2 && b.clauses[0].max_power == 10000 && b.describe() == a.describe());
  // 상대 시그니에게만 거는 아츠는 대상이 있어야 한다(사용자 관전 2026-12-14). 「次の」·다른 효과 문장이 있으면 아니다
  CHECK(a.needs_targets && b.needs_targets);
  CHECK(!parse_arts("次の対戦相手のターンの間、対戦相手のシグニはアタックできない。").needs_targets);
  CHECK(!parse_arts("対戦相手のシグニ１体を対象とし、それをバニッシュする。カードを１枚引く。").needs_targets);
  // ビカム・ユアセルフ(PR-477): 레벨 3에서만
  const ArtsProfile by = parse_arts("以下の３つから２つまで選ぶ。①このカードをあなたのセンタールリグの下に置く。②次のあなたのグロウフェイズの間、"
                                    "あなたのルリグがそのカードと完全に同一のルリグタイプを持つルリグにグロウする場合、グロウコストを支払わずにグロウできる。"
                                    "③次のあなたのグロウフェイズの間、あなたのレベル３のルリグがそのカードと完全に同一のルリグタイプを持つルリグにグロウする場合、レベルを無視してグロウできる。");
  CHECK(by.grow_skip_level == 3 && decode_arts(encode_arts(by)).grow_skip_level == 3);
  CHECK(decode_arts("0 0 0|0,2,0,0,10000,0").clauses.size() == 1);  // 예전 형식(머리 칸 셋)도 읽는다
  int8_t m[32] = {};
  decode_modes("0:3,5:2", m);
  CHECK(m[0] == 3 && m[5] == 2 && m[1] == 0);
}

TEST_CASE("card props: 덱 에디터 검색용 일본어 이름은 lang/ja/의 일본어판에서 읽는다", "설계: 언어별 DB") {
  if (!std::filesystem::exists(wxtest::data_dir() + "/lang/ja/wixoss.db")) return;  // 일본어판이 없는 환경
  const wxtest::CardEntry* e = db().entry(4705);
  CHECK(e && !e->name_ja.empty() && e->name_ja != e->name);
}

TEST_CASE("card props: 표시 언어 ja면 lang/ja/의 일본어판을 열어 이름·능력·클래스 이름이 일본어", "결정 2026-12-13: 표시 언어 설정") {
  if (!std::filesystem::exists(wxtest::data_dir() + "/lang/ja/wixoss.db")) return;  // 일본어판이 없는 환경
  wxtest::CardDb ja;
  ja.set_language("ja");
  CHECK(ja.open(wxtest::data_dir() + "/wixoss.db"));
  const wxtest::CardEntry* e = db().entry(4705);
  const wxtest::CardEntry* j = ja.entry(4705);
  CHECK(e && j && j->name == e->name_ja && j->name != e->name);
  CHECK(ja.text_of(4705).name == j->name);
  if (j && !j->signi_classes.empty() && e && !e->signi_classes.empty()) CHECK(j->signi_classes[0] != e->signi_classes[0]);
}

TEST_CASE("card props: 표시 언어 en이면 lang/en/의 영어판. 번역이 없는 카드는 일본어, 클래스 이름은 영어", "결정 2026-12-22: 카드 DB 영어판") {
  if (!std::filesystem::exists(wxtest::data_dir() + "/lang/en/wixoss.db")) return;  // 영어판이 없는 환경
  wxtest::CardDb en, ja;
  en.set_language("en");
  ja.set_language("ja");
  CHECK(en.open(wxtest::data_dir() + "/wixoss.db") && ja.open(wxtest::data_dir() + "/wixoss.db"));
  const wxtest::CardEntry* e = en.entry(4705);
  const wxtest::CardEntry* j = ja.entry(4705);
  CHECK(e && j && !e->name.empty() && !en.text_of(4705).ability.empty());  // 영어 또는 (번역 전이면) 일본어
  if (e && j && !e->signi_classes.empty()) CHECK(e->signi_classes[0] != j->signi_classes[0]);  // 클래스 이름은 lang/en/strings.conf
}
