#include "auth.h"

#include "strings.h"
#include <cctype>
#include <fstream>
#include <sstream>
#include <vector>

#include "card_db.h"
#include "json.h"
#include "updater.h"

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <wincred.h>
#pragma comment(lib, "advapi32.lib")
#else
#include <cstdlib>
#include <map>
#include <mutex>
#endif

namespace wxframe {

namespace {

std::string lower(std::string s) {
  for (char& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  return s;
}

// https://host/a/b/... → host, [a, b, ...]
bool split_url(const std::string& url, std::string& host, std::vector<std::string>& parts) {
  if (url.rfind("https://", 0) != 0) return false;
  const std::string rest = url.substr(8);
  const size_t slash = rest.find('/');
  host = lower(rest.substr(0, slash));
  if (const size_t at = host.rfind('@'); at != std::string::npos) host = host.substr(at + 1);
  if (const size_t colon = host.find(':'); colon != std::string::npos) host = host.substr(0, colon);
  parts.clear();
  if (slash == std::string::npos) return !host.empty();
  std::stringstream ss(rest.substr(slash + 1));
  std::string p;
  while (std::getline(ss, p, '/'))
    if (!p.empty()) parts.push_back(p);
  return !host.empty();
}

bool is_github(const std::string& host) { return host == "github.com" || host == "raw.githubusercontent.com"; }

#ifdef _WIN32
std::wstring target(const std::string& key) {
  const std::string t = "WXCore:" + key;
  const int n = MultiByteToWideChar(CP_UTF8, 0, t.c_str(), static_cast<int>(t.size()), nullptr, 0);
  std::wstring w(n, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, t.c_str(), static_cast<int>(t.size()), w.data(), n);
  return w;
}
#else
std::mutex g_mu;
std::map<std::string, std::string> g_tokens;  // Windows 밖에서는 실행 동안만
// 안드로이드: WX_TOKEN_FILE(앱 전용 내부 저장소, 다른 앱이 못 읽는다. frame/main.cpp)에 「키\t토큰」 줄로 남긴다.
// g_mu를 잡고 부른다
void tokens_load() {
  static bool done = false;
  const char* path = std::getenv("WX_TOKEN_FILE");
  if (done || !path) return;
  done = true;
  std::ifstream f(path);
  for (std::string line; std::getline(f, line);)
    if (const size_t tab = line.find('\t'); tab != std::string::npos) g_tokens[line.substr(0, tab)] = line.substr(tab + 1);
}
void tokens_save() {
  const char* path = std::getenv("WX_TOKEN_FILE");
  if (!path) return;
  std::ofstream f(path, std::ios::trunc);
  for (const auto& [k, v] : g_tokens) f << k << '\t' << v << '\n';
}
#endif

}  // namespace

std::string auth_key(const std::string& url) {
  std::string host;
  std::vector<std::string> parts;
  if (!split_url(url, host, parts)) return {};
  if (is_github(host) && parts.size() >= 2) {
    std::string repo = parts[1];
    if (repo.size() > 4 && lower(repo.substr(repo.size() - 4)) == ".git") repo.resize(repo.size() - 4);
    return "github.com/" + lower(parts[0]) + "/" + lower(repo);
  }
  return host;
}

std::string auth_owner(const std::string& key) {
  if (key.rfind("github.com/", 0) != 0) return {};
  const size_t slash = key.find('/', 11);
  return slash == std::string::npos ? std::string() : key.substr(11, slash - 11);
}

std::string auth_header(const std::string& url, const std::string& token) {
  std::string host;
  std::vector<std::string> parts;
  split_url(url, host, parts);
  return std::string("Authorization: ") + (is_github(host) ? "token " : "Bearer ") + token;
}

std::string token_message(long user_status, long repo_status, const std::string& key) {
  const std::string repo = key.rfind("github.com/", 0) == 0 ? key.substr(11) : key;
  if (user_status == 401) return wxstr(1016);
  if (user_status != 200) return wxstr(1012);
  if (repo_status == 404 || repo_status == 403)
    return wxstr(1015) + repo + wxstr(1014);
  if (repo_status == 200) return wxstr(1013);
  return wxstr(1012);
}

std::string token_problem(const std::string& key, const std::string& token) {
  if (key.rfind("github.com/", 0) != 0) return wxstr(1011);
  auto status = [&](const std::string& url) {
    std::vector<uint8_t> body;
    std::string err;
    long st = 0;
    Updater::download(url, body, err, nullptr, nullptr, auth_header(url, token), &st);
    return st;
  };
  const long user = status("https://api.github.com/user");
  return token_message(user, user == 200 ? status("https://api.github.com/repos/" + key.substr(11)) : 0, key);
}

bool token_get(const std::string& key, std::string& out) {
  out.clear();
  if (key.empty()) return false;
#ifdef _WIN32
  PCREDENTIALW cred = nullptr;
  if (!CredReadW(target(key).c_str(), CRED_TYPE_GENERIC, 0, &cred)) return false;
  out.assign(reinterpret_cast<const char*>(cred->CredentialBlob), cred->CredentialBlobSize);
  CredFree(cred);
#else
  std::lock_guard<std::mutex> lock(g_mu);
  tokens_load();
  auto it = g_tokens.find(key);
  if (it == g_tokens.end()) return false;
  out = it->second;
#endif
  return !out.empty();
}

bool token_set(const std::string& key, const std::string& token) {
  if (key.empty() || token.empty()) return false;
#ifdef _WIN32
  std::wstring t = target(key);
  std::wstring user = L"x-access-token";
  CREDENTIALW c{};
  c.Type = CRED_TYPE_GENERIC;
  c.TargetName = t.data();
  c.UserName = user.data();
  c.CredentialBlobSize = static_cast<DWORD>(token.size());
  c.CredentialBlob = reinterpret_cast<LPBYTE>(const_cast<char*>(token.data()));
  c.Persist = CRED_PERSIST_LOCAL_MACHINE;
  return CredWriteW(&c, 0) != FALSE;
#else
  std::lock_guard<std::mutex> lock(g_mu);
  tokens_load();
  g_tokens[key] = token;
  tokens_save();
  return true;
#endif
}

void token_erase(const std::string& key) {
#ifdef _WIN32
  CredDeleteW(target(key).c_str(), CRED_TYPE_GENERIC, 0);
#else
  std::lock_guard<std::mutex> lock(g_mu);
  tokens_load();
  g_tokens.erase(key);
  tokens_save();
#endif
}

std::set<std::string> load_auth_skip(const std::string& path) {
  std::set<std::string> out;
  std::ifstream f(path, std::ios::binary);
  if (!f) return out;
  std::stringstream ss;
  ss << f.rdbuf();
  wxtest::Json j;
  if (!wxtest::parse_json(ss.str(), j) || !j.arr()) return out;
  for (const auto& k : *j.arr())
    if (k.str()) out.insert(*k.str());
  return out;
}

bool save_auth_skip(const std::string& path, const std::set<std::string>& keys) {
  std::ofstream f(path, std::ios::binary | std::ios::trunc);
  if (!f) return false;
  f << "[";
  bool first = true;
  for (const auto& k : keys) {
    f << (first ? "" : ", ") << '"';
    for (char c : k)
      if (c != '"' && c != '\\' && static_cast<unsigned char>(c) >= 0x20) f << c;  // 키는 주소 조각뿐
    f << '"';
    first = false;
  }
  f << "]\n";
  return static_cast<bool>(f);
}

std::string auth_skip_path() { return wxtest::data_dir() + "/config/auth_skip.json"; }

}  // namespace wxframe
