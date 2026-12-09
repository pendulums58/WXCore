#pragma once
// 효과음·BGM. SDL3 오디오 장치 하나에 효과음 스트림 여러 개와 BGM 스트림 하나를 묶는다(SDL이 섞는다).
// 효과음 자리(sounds/<자리>): 고른 파일(sounds/<자리>/ 안의 ogg·wav·mp3) → 없으면 sounds/<자리>.ogg|wav|mp3 → 없으면 소리 없음.
// BGM: sounds/bgm/ 안의 파일을 섞어서 차례로 튼다(기본 파일 없음, 사람마다 넣는다).
// 기본 소리는 풀버전 zip에만 들어간다(git에 없음, 원본 assets/sounds/). 업데이트는 sounds/를 건드리지 않는다
#include <cstdint>
#include <future>
#include <map>
#include <memory>
#include <string>
#include <vector>

struct SDL_AudioStream;

namespace wxframe {

class Sounds {
 public:
  // 효과음 자리(설정 창 순서). label은 설정 창에 보인다
  struct Slot {
    const char* slot;
    const char* label;
  };
  static const std::vector<Slot>& slots();

  Sounds();  // 오디오 장치를 못 열면 소리 없이 지나간다
  ~Sounds();
  Sounds(const Sounds&) = delete;
  Sounds& operator=(const Sounds&) = delete;

  void play(const std::string& slot);
  void play_file(const std::string& path);  // 설정 창 미리 듣기
  void update();                            // 매 프레임: BGM 이어 붙이기

  // 고른 파일(sounds/<slot>/ 안의 이름). 빈 문자열 = 기본(sounds/<slot>.*), "-" = 끔
  void set_choice(const std::string& slot, const std::string& file) { choice_[slot] = file; }
  std::string choice(const std::string& slot) const;
  std::string default_path(const std::string& slot) const;  // sounds/<slot>.ogg|wav|mp3 중 있는 것(없으면 빈 문자열)
  static std::vector<std::string> files(const std::string& dir);  // sounds/<dir>/ 안의 소리 파일 이름(정렬)

  int sfx_volume = 70;  // 0~100
  int bgm_volume = 40;
  bool bgm_on = true;
  void next_bgm();  // 지금 곡을 끊고 다음 곡(BGM 폴더를 다시 읽는다)

 private:
  struct Clip {
    int format = 0, channels = 0, freq = 0;  // SDL_AudioFormat
    std::vector<uint8_t> pcm;
  };
  static std::shared_ptr<Clip> decode(const std::string& path);
  std::shared_ptr<Clip> clip(const std::string& path);
  void put(SDL_AudioStream* s, const Clip& c, float gain);

  uint32_t dev_ = 0;  // SDL_AudioDeviceID, 0 = 소리 없음
  std::vector<SDL_AudioStream*> sfx_;
  size_t next_sfx_ = 0;
  SDL_AudioStream* bgm_ = nullptr;
  std::map<std::string, std::shared_ptr<Clip>> cache_;  // 경로 → 소리(못 읽었으면 nullptr)
  std::map<std::string, std::string> choice_;
  std::map<std::string, uint64_t> last_play_;  // 자리 → 마지막으로 튼 시각(ms). 한꺼번에 몰리면 한 번만
  std::vector<std::string> playlist_;
  size_t track_ = 0;
  std::future<std::shared_ptr<Clip>> loading_;  // 다음 곡을 따로 읽는다(긴 mp3를 풀 때 화면이 멈추지 않게)
  bool bgm_playing_ = false;
  size_t bgm_fail_ = 0;  // 못 읽은 곡이 이어진 수. 목록을 다 못 읽으면 next_bgm까지 쉰다
};

}  // namespace wxframe
