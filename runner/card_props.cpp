// 빌드 도구 wx_runner --write-card-props <db>: 일본어 원문에서 카드 속성(card_props 표)을 계산해 그 DB에 쓴다.
// tools/build_db.py가 DB를 만든 뒤, 언어별로 나누기 전에 부른다. 실행 중(AI·덱 검사)에는 이 표만 읽는다(ai/src/ai_props.h)
#include "card_props.h"

#include <sqlite3.h>

#include <cstdio>
#include <string>
#include <vector>

#include "../ai/src/ai_props.h"

namespace wxtest {

namespace {

std::string col(sqlite3_stmt* st, int i) {
  const unsigned char* t = sqlite3_column_text(st, i);
  return t ? reinterpret_cast<const char*>(t) : "";
}

}  // namespace

int write_card_props(const std::string& path, std::string& err) {
  sqlite3* db = nullptr;
  if (sqlite3_open_v2(path.c_str(), &db, SQLITE_OPEN_READWRITE, nullptr) != SQLITE_OK) {
    err = path + ": " + (db ? sqlite3_errmsg(db) : "열 수 없음");
    sqlite3_close(db);
    return -1;
  }
  sqlite3_exec(db,
               "DROP TABLE IF EXISTS card_props;"
               "CREATE TABLE card_props(cid INTEGER PRIMARY KEY, flags INTEGER NOT NULL DEFAULT 0, down_cost INTEGER NOT NULL DEFAULT 0, "
               "key_leave INTEGER NOT NULL DEFAULT 0, modes TEXT, arts TEXT);"
               "BEGIN;",
               nullptr, nullptr, nullptr);
  std::vector<long long> cids;
  sqlite3_stmt* st = nullptr;
  sqlite3_prepare_v2(db, "SELECT cid FROM cards ORDER BY cid", -1, &st, nullptr);
  while (sqlite3_step(st) == SQLITE_ROW) cids.push_back(sqlite3_column_int64(st, 0));
  sqlite3_finalize(st);
  // 일본어 능력 줄 + 라이프 버스트(줄바꿈으로 이음), 설명 번호 slot의 문장(0~15 str, 16~30 능력 줄, 31 라이프 버스트)
  sqlite3_stmt* text = nullptr;
  sqlite3_stmt* desc = nullptr;
  sqlite3_stmt* ins = nullptr;
  sqlite3_prepare_v2(db, "SELECT text FROM strings WHERE cid=? AND lang='ja' AND kind IN (0, 2) ORDER BY kind, idx", -1, &text, nullptr);
  sqlite3_prepare_v2(db, "SELECT text FROM strings WHERE cid=? AND kind=? AND idx=? AND lang='ja' LIMIT 1", -1, &desc, nullptr);
  sqlite3_prepare_v2(db, "INSERT INTO card_props VALUES(?,?,?,?,?,?)", -1, &ins, nullptr);
  int rows = 0;
  for (long long cid : cids) {
    std::string t;
    sqlite3_reset(text);
    sqlite3_bind_int64(text, 1, cid);
    while (sqlite3_step(text) == SQLITE_ROW) t += (t.empty() ? "" : "\n") + col(text, 0);
    const wxai_impl::CardProps p = wxai_impl::props_from_text(t, [&](uint32_t slot) {
      sqlite3_reset(desc);
      sqlite3_bind_int64(desc, 1, cid);
      sqlite3_bind_int(desc, 2, slot < 16 ? 1 : slot < 31 ? 0 : 2);
      sqlite3_bind_int(desc, 3, slot < 16 ? static_cast<int>(slot) : slot < 31 ? static_cast<int>(slot - 16) : 0);
      return sqlite3_step(desc) == SQLITE_ROW ? col(desc, 0) : std::string();
    });
    const std::string modes = wxai_impl::encode_modes(p.mode_score), arts = wxai_impl::encode_arts(p.arts);
    if (!p.flags && !p.down_cost && !p.key_leave && modes.empty() && arts.empty()) continue;
    sqlite3_reset(ins);
    sqlite3_bind_int64(ins, 1, cid);
    sqlite3_bind_int64(ins, 2, p.flags);
    sqlite3_bind_int(ins, 3, p.down_cost);
    sqlite3_bind_int(ins, 4, p.key_leave);
    sqlite3_bind_text(ins, 5, modes.c_str(), -1, SQLITE_TRANSIENT);
    sqlite3_bind_text(ins, 6, arts.c_str(), -1, SQLITE_TRANSIENT);
    if (sqlite3_step(ins) == SQLITE_DONE) ++rows;
  }
  sqlite3_finalize(text);
  sqlite3_finalize(desc);
  sqlite3_finalize(ins);
  sqlite3_exec(db, "COMMIT;", nullptr, nullptr, nullptr);
  sqlite3_close(db);
  return rows;
}

}  // namespace wxtest
