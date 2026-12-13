#pragma once
// 효과음·BGM. SDL3 오디오 장치 하나에 효과음 스트림 여러 개와 BGM 스트림 하나를 묶는다(SDL이 섞는다).
// 효과음 자리(sounds/<자리>): sounds/<자리>.ogg|wav|mp3 → 없으면 소리 없음. 바꾸고 싶으면 그 파일을 바꿔 넣는다(유프로식, 설정 창에서는 고르지 않음).
// BGM: sounds/bgm/<상황>/ 안의 곡(menu·deck·normal·advantage·disadvantage). 고른 곡 하나를 되풀이하거나 폴더 안 곡을 섞어서 차례로(기본 파일 없음).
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
  Sounds();  // 오디오 장치를 못 열면 소리 없이 지나간다
  ~Sounds();
  Sounds(const Sounds&) = delete;
  Sounds& operator=(const Sounds&) = delete;

  void play(const std::string& slot);
  void update();  // 매 프레임: 미뤄 둔 효과음, BGM 이어 붙이기

  int sfx_volume = 70;  // 0~100
  int bgm_volume = 40;
  bool bgm_on = true;
  bool stack = true;  // 같은 자리가 한꺼번에 오면(연출을 끈 드로 5장·코인 2개 등) 조금씩 띄워 그 수만큼. 끄면 한 번만

  static constexpr const char* kBgmFolders[] = {"menu", "deck", "normal", "advantage", "disadvantage"};
  std::map<std::string, std::string> bgm_pick;  // 상황 → 고른 곡 이름(없거나 빈 문자열 = 폴더 안 곡을 섞어서)
  void set_bgm(const std::string& folder);      // 매 프레임: 지금 상황. 바뀌면 곡을 끊고 그 폴더로
  void restart_bgm() { next_bgm(); }            // 고른 곡이 바뀌었을 때
  static std::vector<std::string> bgm_files(const std::string& folder) { return files("bgm/" + folder); }
 private:
  void next_bgm();  // 지금 곡을 끊고 목록을 비운다(다음 update가 BGM 폴더를 다시 읽는다)
  void play_file(const std::string& path);
  static std::string default_path(const std::string& slot);       // sounds/<slot>.ogg|wav|mp3 중 있는 것(없으면 빈 문자열)
  static std::vector<std::string> files(const std::string& dir);  // sounds/<dir>/ 안의 소리 파일 이름(정렬)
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
  std::map<std::string, uint64_t> last_play_;  // 자리 → 마지막으로 튼(틀) 시각(ms)
  std::vector<std::pair<uint64_t, std::string>> pending_;  // 띄워서 틀 효과음(시각, 경로)
  std::vector<std::string> playlist_;
  size_t track_ = 0;
  std::future<std::shared_ptr<Clip>> loading_;  // 다음 곡을 따로 읽는다(긴 mp3를 풀 때 화면이 멈추지 않게)
  std::string bgm_folder_ = "menu";
  std::string loading_folder_;  // loading_이 읽는 곡의 상황(그사이 상황이 바뀌면 버린다)
  bool bgm_playing_ = false;
  size_t bgm_fail_ = 0;  // 못 읽은 곡이 이어진 수. 목록을 다 못 읽으면 next_bgm까지 쉰다
};

}  // namespace wxframe
