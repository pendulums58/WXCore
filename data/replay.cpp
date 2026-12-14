#include "replay.h"

#include <filesystem>
#include <fstream>
#include <sstream>

#include "card_db.h"
#include "json.h"

namespace wxtest {

namespace {

std::string quote(const std::string& s) {
  std::string out = "\"";
  for (char c : s) {
    if (c == '"' || c == '\\') out += '\\';
    if (c == '\n') {
      out += "\\n";
      continue;
    }
    out += c;
  }
  return out + "\"";
}

std::string list(const std::vector<uint32_t>& v) {
  std::string s = "[";
  for (size_t i = 0; i < v.size(); ++i) s += (i ? "," : "") + std::to_string(v[i]);
  return s + "]";
}

bool read_list(const Json* j, std::vector<uint32_t>& out) {
  out.clear();
  if (!j || !j->arr()) return false;
  for (const Json& x : *j->arr()) {
    if (!x.num() || *x.num() < 0) return false;
    out.push_back(static_cast<uint32_t>(*x.num()));
  }
  return true;
}

std::string text_of(const Json* j) { return j && j->str() ? *j->str() : std::string(); }

}  // namespace

std::string replay_to_text(const Replay& r) {
  std::string t = "{\n";
  t += "  \"replay\": " + std::to_string(r.version) + ",\n";
  t += "  \"app\": " + quote(r.app_version) + ",\n";
  t += "  \"api\": " + std::to_string(r.api) + ",\n";
  t += "  \"date\": " + quote(r.date) + ",\n";
  t += "  \"seed\": " + quote(std::to_string(r.seed)) + ",\n";  // 64비트라 문자열로
  t += "  \"flags\": " + std::to_string(r.flags) + ",\n";
  t += "  \"winner\": " + std::to_string(r.winner) + ",\n";
  t += "  \"players\": [\n";
  for (int p = 0; p < 2; ++p) {
    const Replay::Side& s = r.side[p];
    t += "    {\"name\": " + quote(s.name) + ", \"deck\": " + quote(s.deck) + ",\n";
    t += "     \"main\": " + list(s.main) + ",\n     \"main_prints\": " + list(s.main_prints) + ",\n";
    t += "     \"lrig\": " + list(s.lrig) + ",\n     \"lrig_prints\": " + list(s.lrig_prints) + "}";
    t += p == 0 ? ",\n" : "\n";
  }
  t += "  ],\n";
  // 응답은 [고른 값, ...], 취소는 "cancel"
  t += "  \"steps\": [";
  for (size_t i = 0; i < r.steps.size(); ++i) {
    t += i % 20 == 0 ? "\n    " : " ";
    const ReplayStep& st = r.steps[i];
    t += st.surrender >= 0 ? "{\"surrender\": " + std::to_string(st.surrender) + ", \"reason\": " + std::to_string(st.reason) + "}"
         : st.cancel     ? std::string("\"cancel\"")
                         : list(st.picks);
    if (i + 1 < r.steps.size()) t += ",";
  }
  t += "\n  ]\n}\n";
  return t;
}

bool save_replay(const std::string& path, const Replay& r, std::string& error) {
  const std::string t = replay_to_text(r);
  std::error_code ec;
  if (const auto dir = std::filesystem::path(path).parent_path(); !dir.empty()) std::filesystem::create_directories(dir, ec);
  std::ofstream f(path, std::ios::binary);
  if (!f) {
    error = path + ": 쓸 수 없음";
    return false;
  }
  f << t;
  return static_cast<bool>(f);
}

bool load_replay(const std::string& path, Replay& r, std::string& error) {
  std::ifstream f(path, std::ios::binary);
  if (!f) {
    error = path + ": 열 수 없음";
    return false;
  }
  std::stringstream ss;
  ss << f.rdbuf();
  if (!parse_replay(ss.str(), r, error)) {
    error = path + ": " + error;
    return false;
  }
  return true;
}

bool parse_replay(const std::string& text, Replay& r, std::string& error) {
  Json j;
  if (!parse_json(text, j) || !j.obj()) {
    error = "JSON 형식 오류";
    return false;
  }
  r = Replay{};
  if (const Json* v = j.get("replay"); !v || !v->num() || *v->num() != 1) {
    error = "모르는 리플레이 판";
    return false;
  }
  r.app_version = text_of(j.get("app"));
  r.date = text_of(j.get("date"));
  if (const Json* v = j.get("api"); v && v->num()) r.api = static_cast<uint32_t>(*v->num());
  if (const Json* v = j.get("flags"); v && v->num()) r.flags = static_cast<uint32_t>(*v->num());
  if (const Json* v = j.get("winner"); v && v->num()) r.winner = static_cast<int>(*v->num());
  try {
    r.seed = std::stoull(text_of(j.get("seed")));
  } catch (...) {
    error = "시드가 없음";
    return false;
  }
  const Json* ps = j.get("players");
  if (!ps || !ps->arr() || ps->arr()->size() != 2) {
    error = "players는 둘";
    return false;
  }
  for (int p = 0; p < 2; ++p) {
    const Json& o = (*ps->arr())[p];
    Replay::Side& s = r.side[p];
    s.name = text_of(o.get("name"));
    s.deck = text_of(o.get("deck"));
    if (!read_list(o.get("main"), s.main) || !read_list(o.get("main_prints"), s.main_prints) ||
        !read_list(o.get("lrig"), s.lrig) || !read_list(o.get("lrig_prints"), s.lrig_prints)) {
      error = "덱 형식 오류";
      return false;
    }
  }
  const Json* st = j.get("steps");
  if (!st || !st->arr()) {
    error = "steps가 없음";
    return false;
  }
  for (const Json& x : *st->arr()) {
    ReplayStep step;
    if (x.str() && *x.str() == "cancel") step.cancel = true;
    else if (const Json* sv = x.get("surrender"); sv && sv->num()) {
      step.surrender = static_cast<int>(*sv->num());
      if (const Json* rv = x.get("reason"); rv && rv->num()) step.reason = static_cast<uint32_t>(*rv->num());
    }
    else if (!read_list(&x, step.picks)) {
      error = "응답 형식 오류";
      return false;
    }
    r.steps.push_back(std::move(step));
  }
  return true;
}

std::string replay_dir() { return data_dir() + "/replays"; }

}  // namespace wxtest
