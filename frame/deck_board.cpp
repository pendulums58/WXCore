#include "deck_board.h"

#include <curl/curl.h>

#include <fstream>
#include <random>
#include <sstream>

#include "auth.h"
#include "card_db.h"
#include "json.h"
#include "strings.h"
#include "updater.h"

namespace wxframe {

std::string board_url(const std::string& configs_path) {
  std::ifstream f(configs_path, std::ios::binary);
  std::stringstream ss;
  ss << f.rdbuf();
  wxtest::Json j;
  if (!wxtest::parse_json(ss.str(), j)) return {};
  if (auto* list = j.get("urls"); list && list->arr())
    for (const auto& u : *list->arr()) {
      const wxtest::Json *type = u.get("type"), *url = u.get("url");
      if (type && type->str() && *type->str() == "board" && url && url->str() && url->str()->rfind("https://", 0) == 0)
        return *url->str();
    }
  return {};
}

namespace {
void read_post(const wxtest::Json& j, BoardPost& p) {
  auto num = [&](const char* k) {
    const wxtest::Json* v = j.get(k);
    return v && v->num() ? *v->num() : 0;
  };
  auto str = [&](const char* k) {
    const wxtest::Json* v = j.get(k);
    return v && v->str() ? *v->str() : std::string();
  };
  p.id = num("id");
  p.likes = num("likes");
  p.created = num("created");
  p.title = str("title");
  p.author = str("author");
  p.format = str("format");
  p.body = str("body");
  p.deck = str("deck");
}
}  // namespace

bool parse_board_list(const std::string& json, std::vector<BoardPost>& out, bool& more) {
  wxtest::Json j;
  if (!wxtest::parse_json(json, j)) return false;
  const wxtest::Json* posts = j.get("posts");
  if (!posts || !posts->arr()) return false;
  out.clear();
  for (const auto& p : *posts->arr()) {
    BoardPost post;
    read_post(p, post);
    if (post.id > 0) out.push_back(std::move(post));
  }
  const wxtest::Json* m = j.get("more");
  more = m && m->boolean() && *m->boolean();
  return true;
}

bool parse_board_post(const std::string& json, BoardPost& out) {
  wxtest::Json j;
  if (!wxtest::parse_json(json, j) || !j.obj()) return false;
  read_post(j, out);
  return out.id > 0;
}

std::string board_error(const std::string& json) {
  wxtest::Json j;
  if (!wxtest::parse_json(json, j)) return {};
  const wxtest::Json* e = j.get("error");
  return e && e->str() ? *e->str() : std::string();
}

std::string json_quote(const std::string& s) {
  std::string out = "\"";
  for (char c : s) {
    if (c == '\n') out += "\\n";
    else if (c == '"' || c == '\\') out += '\\', out += c;
    else if (static_cast<unsigned char>(c) >= 0x20) out += c;
  }
  return out + "\"";
}

std::string url_escape(const std::string& s) {
  char* e = curl_easy_escape(nullptr, s.c_str(), static_cast<int>(s.size()));
  std::string out = e ? e : "";
  curl_free(e);
  return out;
}

std::string board_voter_id() {
  const std::string path = wxtest::data_dir() + "/config/board_id.txt";
  std::string id;
  if (std::ifstream f(path); f) f >> id;
  if (id.size() >= 16) return id;
  std::random_device rd;  // 대전과 상관없는 기기 id라 코어 PRNG를 쓰지 않는다
  static const char hex[] = "0123456789abcdef";
  id.clear();
  for (int i = 0; i < 32; ++i) id += hex[rd() % 16];
  std::ofstream(path, std::ios::binary) << id;
  return id;
}

BoardClient::~BoardClient() {
  stop_ = true;
  if (worker_.joinable()) worker_.join();
}

bool BoardClient::send(const std::string& tag, const char* method, const std::string& path, const std::string& body) {
  if (busy_) return false;
  std::lock_guard<std::mutex> lock(mu_);
  const std::string base = board_url(wxtest::data_dir() + "/config/configs.json");
  std::string token;
  if (base.empty()) {
    error_ = wxstr(1735);
    return false;
  }
  if (!token_get(auth_key(base), token)) {
    error_ = wxstr(1695);
    return false;
  }
  error_.clear();
  if (worker_.joinable()) worker_.join();
  busy_ = true;
  done_ = false;
  worker_ = std::thread([this, tag, url = base + path, token, m = std::string(method), body] {
    std::vector<uint8_t> out;
    Result r;
    r.tag = tag;
    // 서버는 4xx에 {"error"}를 담아 보낸다. 실패해도 본문을 읽으려고 상태 코드로 판단한다
    Updater::download(url, out, r.err, nullptr, &stop_, auth_header(url, token), &r.status, m == "GET" ? nullptr : m.c_str(),
                      m == "GET" ? nullptr : &body, /*fail_on_error=*/false);
    r.body.assign(out.begin(), out.end());
    if (r.status == 401) r.err = wxstr(1694);
    else if (r.status >= 400) {
      const std::string e = board_error(r.body);
      r.err = e.empty() ? wxstr(1734) + std::to_string(r.status) : e;
    }
    std::lock_guard<std::mutex> lock(mu_);
    result_ = std::move(r);
    done_ = true;
    busy_ = false;
  });
  return true;
}

bool BoardClient::take(Result& out) {
  std::lock_guard<std::mutex> lock(mu_);
  if (!done_) return false;
  out = std::move(result_);
  done_ = false;
  return true;
}

std::string BoardClient::error() const {
  std::lock_guard<std::mutex> lock(mu_);
  return error_;
}

}  // namespace wxframe
