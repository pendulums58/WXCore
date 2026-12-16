#include "textures.h"

#include <SDL3/SDL.h>

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <filesystem>

#include "card_db.h"
#include "pic_downloader.h"

#define STB_IMAGE_IMPLEMENTATION
#define STBI_ONLY_JPEG
#define STBI_ONLY_PNG
#include <stb_image.h>

#include <memory>

namespace wxframe {

namespace fs = std::filesystem;

namespace {
constexpr size_t kMaxCards = 300;  // 이만큼 넘게 쌓이면 오래 안 쓴 것부터 지운다
constexpr int kUploadsPerFrame = 4;  // 한 프레임에 올리는 그림 수(폰)
}

Textures::Textures(SDL_Renderer* r) : renderer_(r) { find_dirs(); }

void Textures::find_dirs() {
  dirs_.clear();
  // 데이터 폴더의 pics/를 우선순위가 높은 것부터
  const auto dirs = wxtest::data_dirs();
  for (auto d = dirs.rbegin(); d != dirs.rend(); ++d)
    if (fs::is_directory(fs::path(*d) / "pics")) dirs_.push_back((fs::path(*d) / "pics").string());
}

Textures::~Textures() {
  {
    std::lock_guard lock(mutex_);
    stop_ = true;
  }
  wake_.notify_all();
  for (auto& t : workers_) t.join();
  for (auto& [key, p] : full_) destroy(p.tex);
  for (auto& [key, p] : cache_) destroy(p.tex);
  for (auto& [name, t] : files_) destroy(t);
}

void Textures::destroy(const Texture& t) {
  if (t.id) SDL_DestroyTexture(reinterpret_cast<SDL_Texture*>(t.id));
}

void Textures::begin_frame() {
  ++frame_;
  if (reload_) {
    reload_ = false;
    for (auto* m : {&cache_, &full_}) {
      for (auto& [key, p] : *m) destroy(p.tex);
      m->clear();
    }
    find_dirs();
    return;
  }
  take_loaded();
  for (auto it = full_.begin(); it != full_.end();)  // 큰 그림은 화면에서 사라지면 바로 지운다
    if (it->second.used + 1 < frame_) {
      destroy(it->second.tex);
      it = full_.erase(it);
    } else {
      ++it;
    }
  // 새로 받은 그림: 「없음」으로 기억한 것을 지워 다시 찾게 한다
  if (downloader_)
    for (const auto& stem : downloader_->take_done()) {
      const size_t us = stem.find('_');
      const auto cid = static_cast<uint32_t>(std::strtoul(stem.c_str(), nullptr, 10));
      const int idx = us == std::string::npos ? 1 : std::atoi(stem.c_str() + us + 1);
      if (auto it = cache_.find({cid, idx}); it != cache_.end()) {
        destroy(it->second.tex);
        cache_.erase(it);
      }
      if (dirs_.empty() || fs::path(dirs_.back()) != fs::path(wxtest::data_dir()) / "pics") find_dirs();  // 최상단 pics/가 새로 생겼다
    }
  if (cache_.size() <= kMaxCards) return;
  // 지난 프레임에 쓴 것은 남긴다. 3/4로 줄인다
  std::vector<std::pair<uint64_t, std::pair<uint32_t, int>>> order;
  for (const auto& [key, p] : cache_)
    if (p.used + 1 < frame_) order.emplace_back(p.used, key);
  std::sort(order.begin(), order.end());
  for (const auto& [used, key] : order) {
    if (cache_.size() <= kMaxCards * 3 / 4) break;
    destroy(cache_[key].tex);
    cache_.erase(key);
  }
}

std::string Textures::find_card(const Key& key) const {
  // 판본 1 = <cid>, 판본 n = <cid>_<n>(설계: 이미지 파일)
  const std::string stem = std::to_string(key.first) + (key.second > 1 ? "_" + std::to_string(key.second) : "");
  for (const auto& d : dirs_)
    for (const char* ext : {".jpg", ".png"})
      if (const std::string path = d + "/" + stem + ext; fs::exists(path)) return path;
  return {};
}

const Texture& Textures::card(uint32_t cid, int idx) {
  if (idx < 1) idx = 1;
  const Key key{cid, idx};
  auto it = cache_.find(key);
  if (it != cache_.end()) {
    it->second.used = frame_;
    if (!it->second.tex.id && !it->second.loading && idx > 1) return card(cid, 1);
    return it->second.tex;
  }
  const std::string path = find_card(key);
  CardPic pic;
  pic.used = frame_;
  if (!path.empty() && !workers_.empty()) {
    pic.loading = true;
    {
      std::lock_guard lock(mutex_);
      queue_.emplace_back(key, path);
    }
    wake_.notify_one();
    return (cache_[key] = pic).tex;
  }
  if (!path.empty()) pic.tex = load(path);
  cache_[key] = pic;
  if (!pic.tex.id && downloader_) downloader_->request(std::to_string(cid) + (idx > 1 ? "_" + std::to_string(idx) : ""));
  if (!pic.tex.id && idx > 1) return card(cid, 1);
  return cache_[key].tex;
}

const Texture& Textures::card_full(uint32_t cid, int idx) {
  if (workers_.empty()) return card(cid, idx);
  const Key key{cid, std::max(1, idx)};
  auto it = full_.find(key);
  if (it == full_.end()) {
    const std::string path = find_card(key);
    it = full_.emplace(key, CardPic{path.empty() ? Texture{} : load(path), frame_}).first;
  }
  it->second.used = frame_;
  return it->second.tex.id ? it->second.tex : card(cid, idx);
}

void Textures::set_async() {
  if (workers_.empty())
    for (int i = 0; i < 2; ++i) workers_.emplace_back([this] { work(); });
}

void Textures::work() {
  for (;;) {
    std::pair<Key, std::string> job;
    {
      std::unique_lock lock(mutex_);
      wake_.wait(lock, [&] { return stop_ || !queue_.empty(); });
      if (stop_) return;
      job = std::move(queue_.back());
      queue_.pop_back();
    }
    Pixels out;
    int w = 0, h = 0, n = 0;
    if (const std::unique_ptr<stbi_uc, void (*)(void*)> px(stbi_load(job.second.c_str(), &w, &h, &n, 4), stbi_image_free); px && w > 1 && h > 1) {
      // 가로세로 절반: 2x2 평균
      out.w = w / 2;
      out.h = h / 2;
      out.rgba.resize(static_cast<size_t>(out.w) * out.h * 4);
      const size_t row = static_cast<size_t>(w) * 4;
      for (int y = 0; y < out.h; ++y) {
        const stbi_uc* s = px.get() + row * (static_cast<size_t>(y) * 2);
        unsigned char* d = out.rgba.data() + static_cast<size_t>(y) * out.w * 4;
        for (int x = 0; x < out.w; ++x, s += 8, d += 4)
          for (int c = 0; c < 4; ++c) d[c] = static_cast<unsigned char>((s[c] + s[c + 4] + s[row + c] + s[row + c + 4] + 2) / 4);
      }
    }
    std::lock_guard lock(mutex_);
    loaded_.emplace_back(job.first, std::move(out));
  }
}

void Textures::take_loaded() {
  if (workers_.empty()) return;
  std::vector<std::pair<Key, Pixels>> done;
  {
    std::lock_guard lock(mutex_);
    const size_t n = std::min<size_t>(loaded_.size(), kUploadsPerFrame);
    done.assign(std::make_move_iterator(loaded_.begin()), std::make_move_iterator(loaded_.begin() + static_cast<std::ptrdiff_t>(n)));
    loaded_.erase(loaded_.begin(), loaded_.begin() + static_cast<std::ptrdiff_t>(n));
    // 빠르게 밀고 지나간 그림은 풀지 않는다. 다시 보이면 그때 부탁한다
    std::erase_if(queue_, [&](const auto& q) {
      const auto it = cache_.find(q.first);
      if (it != cache_.end() && it->second.used + 2 >= frame_) return false;
      if (it != cache_.end()) cache_.erase(it);
      return true;
    });
  }
  for (const auto& [key, px] : done) {
    const auto it = cache_.find(key);
    if (it == cache_.end() || !it->second.loading) continue;  // 그사이 지웠다(reload 등)
    it->second.loading = false;
    if (px.w) it->second.tex = upload(px.rgba.data(), px.w, px.h);
  }
}

const Texture& Textures::file(const std::string& name) {
  auto it = files_.find(name);
  if (it != files_.end()) return it->second;
  Texture t;
  for (const char* ext : {".jpg", ".png"}) {
    const std::string path = wxtest::data_dir() + "/textures/" + name + ext;
    if (fs::exists(path)) t = load(path);
    if (t.id) break;
  }
  return files_[name] = t;
}

const Texture& Textures::skin(const std::string& slot) {
  if (auto it = skins_.find(slot); it != skins_.end() && !it->second.empty()) {
    const Texture& t = path(wxtest::data_dir() + "/textures/" + slot + "/" + it->second);
    if (t.id) return t;
  }
  return file(slot);
}

std::string Textures::skin_choice(const std::string& slot) const {
  auto it = skins_.find(slot);
  return it == skins_.end() ? std::string() : it->second;
}

std::vector<std::string> Textures::skin_files(const std::string& slot) {
  std::vector<std::string> out;
  std::error_code ec;
  for (const auto& e : fs::directory_iterator(fs::path(wxtest::data_dir()) / "textures" / slot, ec)) {
    std::string ext = e.path().extension().string();
    std::transform(ext.begin(), ext.end(), ext.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    if (e.is_regular_file() && (ext == ".jpg" || ext == ".jpeg" || ext == ".png")) out.push_back(e.path().filename().string());
  }
  std::sort(out.begin(), out.end());
  return out;
}

const Texture& Textures::path(const std::string& full) {
  auto it = files_.find(full);
  if (it != files_.end()) return it->second;
  return files_[full] = load(full);
}

Texture Textures::load(const std::string& path) {
  int w = 0, h = 0, n = 0;
  stbi_uc* px = stbi_load(path.c_str(), &w, &h, &n, 4);
  if (!px) return {};
  const Texture t = upload(px, w, h);
  stbi_image_free(px);
  return t;
}

Texture Textures::upload(const unsigned char* rgba, int w, int h) {
  Texture t;
  SDL_Texture* tex = SDL_CreateTexture(renderer_, SDL_PIXELFORMAT_ABGR8888, SDL_TEXTUREACCESS_STATIC, w, h);
  if (!tex) return t;
  SDL_UpdateTexture(tex, nullptr, rgba, w * 4);
  SDL_SetTextureScaleMode(tex, SDL_SCALEMODE_LINEAR);
  t.id = reinterpret_cast<ImTextureID>(tex);
  t.w = w;
  t.h = h;
  return t;
}

}  // namespace wxframe
