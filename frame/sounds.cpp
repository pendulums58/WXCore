#include "sounds.h"

#include "strings.h"
#include <SDL3/SDL.h>

#include <algorithm>
#include <cctype>
#include <chrono>
#include <filesystem>
#include <fstream>
#include <random>

#include "card_db.h"

#define STB_VORBIS_HEADER_ONLY
#include <stb_vorbis.c>  // 구현은 vorbis.c

#define DR_MP3_IMPLEMENTATION
#include "dr_mp3.h"

namespace wxframe {

namespace fs = std::filesystem;

namespace {
constexpr int kSfxStreams = 8;      // 동시에 나는 효과음 수
constexpr uint64_t kSameSlotMs = 60;  // 같은 자리가 이보다 빨리 또 오면(드로 5장 등) 한 번만

std::string sounds_dir() { return wxtest::data_dir() + "/sounds"; }

bool is_sound(const fs::path& p) {
  std::string ext = p.extension().string();
  std::transform(ext.begin(), ext.end(), ext.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
  return ext == ".ogg" || ext == ".wav" || ext == ".mp3";
}
}  // namespace

const std::vector<Sounds::Slot>& Sounds::slots() {
  static const std::vector<Slot> s = {
      {"draw", wxstr(1166)},          {"summon", wxstr(1414)}, {"grow", wxstr(1128)},     {"attack", wxstr(1033)},
      {"banish", wxstr(1413)},      {"crush", wxstr(1252)},       {"burst", wxstr(1040)}, {"ena", wxstr(1412)},
      {"arts", wxstr(1411)},     {"guard", wxstr(1036)},         {"turn", wxstr(1410)},    {"win", wxstr(1409)},
      {"lose", wxstr(1408)},          {"click", wxstr(1407)}};
  return s;
}

Sounds::Sounds() {
  if (!SDL_InitSubSystem(SDL_INIT_AUDIO)) return;
  dev_ = SDL_OpenAudioDevice(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, nullptr);
  if (!dev_) return;
  SDL_AudioSpec spec;
  if (!SDL_GetAudioDeviceFormat(dev_, &spec, nullptr)) spec = {SDL_AUDIO_F32, 2, 48000};
  auto make = [&] {
    SDL_AudioStream* s = SDL_CreateAudioStream(&spec, &spec);
    if (s && !SDL_BindAudioStream(dev_, s)) {
      SDL_DestroyAudioStream(s);
      s = nullptr;
    }
    return s;
  };
  for (int i = 0; i < kSfxStreams; ++i)
    if (SDL_AudioStream* s = make()) sfx_.push_back(s);
  bgm_ = make();
  SDL_ResumeAudioDevice(dev_);
}

Sounds::~Sounds() {
  if (loading_.valid()) loading_.wait();
  for (SDL_AudioStream* s : sfx_) SDL_DestroyAudioStream(s);
  if (bgm_) SDL_DestroyAudioStream(bgm_);
  if (dev_) SDL_CloseAudioDevice(dev_);
  if (dev_) SDL_QuitSubSystem(SDL_INIT_AUDIO);
}

std::string Sounds::choice(const std::string& slot) const {
  auto it = choice_.find(slot);
  return it == choice_.end() ? std::string() : it->second;
}

std::string Sounds::default_path(const std::string& slot) const {
  std::error_code ec;
  for (const char* ext : {".ogg", ".wav", ".mp3"}) {
    const std::string p = sounds_dir() + "/" + slot + ext;
    if (fs::is_regular_file(p, ec)) return p;
  }
  return {};
}

std::vector<std::string> Sounds::files(const std::string& dir) {
  std::vector<std::string> out;
  std::error_code ec;
  for (const auto& e : fs::directory_iterator(fs::path(sounds_dir()) / dir, ec))
    if (e.is_regular_file() && is_sound(e.path())) out.push_back(e.path().filename().string());
  std::sort(out.begin(), out.end());
  return out;
}

std::shared_ptr<Sounds::Clip> Sounds::decode(const std::string& path) {
  std::ifstream f(fs::path(path), std::ios::binary);
  if (!f) return nullptr;
  const std::vector<uint8_t> data((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());
  if (data.empty()) return nullptr;
  auto c = std::make_shared<Clip>();
  std::string ext = fs::path(path).extension().string();
  std::transform(ext.begin(), ext.end(), ext.begin(), [](unsigned char ch) { return static_cast<char>(std::tolower(ch)); });
  if (ext == ".wav") {
    SDL_AudioSpec spec;
    Uint8* buf = nullptr;
    Uint32 len = 0;
    if (!SDL_LoadWAV_IO(SDL_IOFromConstMem(data.data(), data.size()), true, &spec, &buf, &len)) return nullptr;
    c->format = spec.format;
    c->channels = spec.channels;
    c->freq = spec.freq;
    c->pcm.assign(buf, buf + len);
    SDL_free(buf);
  } else if (ext == ".ogg") {
    int channels = 0, rate = 0;
    short* out = nullptr;
    const int frames = stb_vorbis_decode_memory(data.data(), static_cast<int>(data.size()), &channels, &rate, &out);
    if (frames <= 0 || !out) return nullptr;
    c->format = SDL_AUDIO_S16;
    c->channels = channels;
    c->freq = rate;
    const uint8_t* p = reinterpret_cast<const uint8_t*>(out);
    c->pcm.assign(p, p + static_cast<size_t>(frames) * channels * sizeof(short));
    free(out);
  } else if (ext == ".mp3") {
    drmp3_config cfg{};
    drmp3_uint64 frames = 0;
    drmp3_int16* out = drmp3_open_memory_and_read_pcm_frames_s16(data.data(), data.size(), &cfg, &frames, nullptr);
    if (!out || frames == 0) {
      drmp3_free(out, nullptr);
      return nullptr;
    }
    c->format = SDL_AUDIO_S16;
    c->channels = static_cast<int>(cfg.channels);
    c->freq = static_cast<int>(cfg.sampleRate);
    const uint8_t* p = reinterpret_cast<const uint8_t*>(out);
    c->pcm.assign(p, p + static_cast<size_t>(frames) * cfg.channels * sizeof(drmp3_int16));
    drmp3_free(out, nullptr);
  } else {
    return nullptr;
  }
  if (c->channels <= 0 || c->freq <= 0 || c->pcm.empty()) return nullptr;  return c;
}

std::shared_ptr<Sounds::Clip> Sounds::clip(const std::string& path) {
  auto it = cache_.find(path);
  if (it != cache_.end()) return it->second;
  return cache_[path] = decode(path);
}

void Sounds::put(SDL_AudioStream* s, const Clip& c, float gain) {
  SDL_ClearAudioStream(s);
  const SDL_AudioSpec spec{static_cast<SDL_AudioFormat>(c.format), c.channels, c.freq};
  SDL_SetAudioStreamFormat(s, &spec, nullptr);
  SDL_SetAudioStreamGain(s, gain);
  SDL_PutAudioStreamData(s, c.pcm.data(), static_cast<int>(c.pcm.size()));
}

void Sounds::play(const std::string& slot) {
  if (!dev_ || sfx_.empty() || sfx_volume <= 0) return;
  const uint64_t now = SDL_GetTicks();
  if (auto it = last_play_.find(slot); it != last_play_.end() && now - it->second < kSameSlotMs) return;
  last_play_[slot] = now;
  const std::string pick = choice(slot);
  if (pick == "-") return;
  std::string path;
  if (!pick.empty()) path = sounds_dir() + "/" + slot + "/" + pick;
  std::error_code ec;
  if (path.empty() || !fs::is_regular_file(path, ec)) path = default_path(slot);
  if (!path.empty()) play_file(path);
}

void Sounds::play_file(const std::string& path) {
  if (!dev_ || sfx_.empty()) return;
  const std::shared_ptr<Clip> c = clip(path);
  if (!c) return;
  // 비어 있는 스트림, 없으면 가장 오래전에 쓴 것
  SDL_AudioStream* s = nullptr;
  for (size_t i = 0; i < sfx_.size() && !s; ++i)
    if (SDL_GetAudioStreamQueued(sfx_[(next_sfx_ + i) % sfx_.size()]) == 0) s = sfx_[(next_sfx_ + i) % sfx_.size()];
  if (!s) s = sfx_[next_sfx_];
  next_sfx_ = (next_sfx_ + 1) % sfx_.size();
  put(s, *c, sfx_volume / 100.0f);
}

void Sounds::next_bgm() {
  if (bgm_) SDL_ClearAudioStream(bgm_);
  bgm_playing_ = false;
  playlist_.clear();
  bgm_fail_ = 0;
}

void Sounds::update() {
  if (!bgm_) return;
  if (!bgm_on || bgm_volume <= 0) {
    if (bgm_playing_) next_bgm();
    return;
  }
  SDL_SetAudioStreamGain(bgm_, bgm_volume / 100.0f);
  if (bgm_playing_ && SDL_GetAudioStreamQueued(bgm_) > 0) return;
  bgm_playing_ = false;
  if (loading_.valid()) {
    if (loading_.wait_for(std::chrono::seconds(0)) != std::future_status::ready) return;
    if (const std::shared_ptr<Clip> c = loading_.get()) {
      put(bgm_, *c, bgm_volume / 100.0f);
      bgm_playing_ = true;
      bgm_fail_ = 0;
    } else {
      ++bgm_fail_;
    }
    return;
  }
  if (bgm_fail_ > 0 && bgm_fail_ >= playlist_.size()) return;
  // 곡 목록을 다 돌았으면 폴더를 다시 읽고 섞는다(그사이 넣은 곡도 들어간다)
  if (track_ >= playlist_.size()) {
    playlist_ = files("bgm");
    if (playlist_.empty()) return;
    std::shuffle(playlist_.begin(), playlist_.end(), std::mt19937(static_cast<uint32_t>(SDL_GetTicks())));
    track_ = 0;
  }
  const std::string path = sounds_dir() + "/bgm/" + playlist_[track_++];
  loading_ = std::async(std::launch::async, [path] { return decode(path); });
}

}  // namespace wxframe
