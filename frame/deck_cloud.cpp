#include "deck_cloud.h"

#include <curl/curl.h>

#include <fstream>
#include <sstream>

#include "auth.h"
#include "card_db.h"
#include "json.h"
#include "strings.h"
#include "updater.h"

namespace wxframe {

std::string deck_cloud_url(const std::string& configs_path) {
  std::ifstream f(configs_path, std::ios::binary);
  std::stringstream ss;
  ss << f.rdbuf();
  wxtest::Json j;
  if (!wxtest::parse_json(ss.str(), j)) return {};
  if (auto* list = j.get("urls"); list && list->arr())
    for (const auto& u : *list->arr()) {
      const wxtest::Json *type = u.get("type"), *url = u.get("url");
      if (type && type->str() && *type->str() == "decks" && url && url->str() && url->str()->rfind("https://", 0) == 0)
        return *url->str();
    }
  return {};
}

bool parse_deck_list(const std::string& json, DeckList& out) {
  wxtest::Json j;
  if (!wxtest::parse_json(json, j) || !j.obj()) return false;
  out.clear();
  for (const auto& [name, text] : *j.obj())
    if (text.str()) out.emplace_back(name, *text.str());
  return true;
}

DeckCloud::~DeckCloud() {
  stop_ = true;
  if (worker_.joinable()) worker_.join();
}

bool DeckCloud::send(const char* method, const std::string& name, const std::string& body) {
  if (busy_) return false;
  std::lock_guard<std::mutex> lock(mu_);
  const std::string base = deck_cloud_url(wxtest::data_dir() + "/config/configs.json");
  std::string token;
  if (base.empty()) {
    message_ = wxstr(1696);
    return false;
  }
  if (!token_get(auth_key(base), token)) {
    message_ = wxstr(1695);
    return false;
  }
  std::string url = base;
  if (!name.empty()) {
    char* e = curl_easy_escape(nullptr, name.c_str(), static_cast<int>(name.size()));
    url += std::string("/") + e;
    curl_free(e);
  }
  if (worker_.joinable()) worker_.join();
  busy_ = true;
  worker_ = std::thread([this, url, token, m = std::string(method), body] {
    std::vector<uint8_t> out;
    std::string err;
    long status = 0;
    const bool ok = Updater::download(url, out, err, nullptr, &stop_, auth_header(url, token), &status,
                                      m == "GET" ? nullptr : m.c_str(), m == "PUT" ? &body : nullptr);
    DeckList list;
    {
      std::lock_guard<std::mutex> lock(mu_);
      if (ok && parse_deck_list(std::string(out.begin(), out.end()), list)) {
        decks_ = std::move(list);
        loaded_ = true;
        message_.clear();
      } else if (status == 401) {
        message_ = wxstr(1694);
      } else if (status == 413) {
        message_ = wxstr(1693);
      } else {
        message_ = err.empty() ? wxstr(1692) : err;
      }
    }
    busy_ = false;
  });
  return true;
}

bool DeckCloud::loaded() const {
  std::lock_guard<std::mutex> lock(mu_);
  return loaded_;
}

DeckList DeckCloud::decks() const {
  std::lock_guard<std::mutex> lock(mu_);
  return decks_;
}

std::string DeckCloud::message() const {
  std::lock_guard<std::mutex> lock(mu_);
  return message_;
}

}  // namespace wxframe
