#pragma once
// 카드 이미지 텍스처. YGOPro처럼 pics/<cid>.jpg를 찾는다. 판본 2부터는 pics/<cid>_<idx>.jpg(없으면 기본 그림).
// 찾는 순서: expansions/pics/ → repositories/*/pics/ → pics/ (데이터 폴더 기준, data_dirs의 역순). 처음 쓸 때 읽는다.
// 어디에도 없으면 그림 받기(PicDownloader)에 부탁하고, 받아지면 다음 프레임부터 보인다.
// 화면 그림 자리(skin): cover(메인 덱 뒷면)·cover_lrig(루리그 덱 뒷면)·bg(장·채팅 배경)·menu_bg(메뉴 배경)·deck_bg(덱 에디터 배경).
// textures/<자리>/ 폴더의 jpg·png 중 설정에서 고른 것, 안 골랐으면 textures/<자리>.jpg|png. 없으면 프레임이 직접 그린다.
#include <imgui.h>

#include <cstdint>
#include <map>
#include <string>
#include <vector>

struct SDL_Renderer;
namespace wxframe {
class PicDownloader;
}
struct SDL_Texture;

namespace wxframe {

struct Texture {
  ImTextureID id = 0;  // 0이면 없음
  int w = 0, h = 0;
};

class Textures {
 public:
  explicit Textures(SDL_Renderer* r);
  ~Textures();
  Textures(const Textures&) = delete;
  Textures& operator=(const Textures&) = delete;

  // 프레임 시작에 부른다. 오래 안 쓴 카드 그림을 지워 그래픽 메모리가 쌓이지 않게 한다
  void begin_frame();
  // 카드 그림을 모두 버리고 pics/ 폴더를 다시 찾는다(저장소를 새로 받았을 때). 다음 begin_frame에서
  void reload() { reload_ = true; }
  void set_downloader(PicDownloader* d) { downloader_ = d; }
  // 판본 idx(1부터)의 그림. 그 판본 그림이 없으면 기본 그림, 그것도 없으면 id 0. 실패도 기억해서 다시 찾지 않는다
  const Texture& card(uint32_t cid, int idx = 1);
  // textures/<name>(.jpg 또는 .png). 없으면 id 0
  const Texture& file(const std::string& name);
  // 화면 그림 자리. 고른 그림이 없거나 못 읽으면 textures/<slot>, 그것도 없으면 id 0
  const Texture& skin(const std::string& slot);
  // 고른 그림(textures/<slot>/ 안의 파일 이름). 빈 문자열 = 기본(textures/<slot>)
  void set_skin(const std::string& slot, const std::string& file) { skins_[slot] = file; }
  std::string skin_choice(const std::string& slot) const;
  // textures/<slot>/ 안의 jpg·png 파일 이름(정렬)
  static std::vector<std::string> skin_files(const std::string& slot);
  // 경로로(텍스트 아이콘 등). 없으면 id 0
  const Texture& path(const std::string& full);

 private:
  struct CardPic {
    Texture tex;       // id 0이면 그림 없음(판본이면 기본 그림을 쓴다)
    uint64_t used = 0;  // 마지막으로 쓴 프레임
  };
  Texture load(const std::string& path);
  void find_dirs();
  static void destroy(const Texture& t);

  SDL_Renderer* renderer_;
  std::vector<std::string> dirs_;
  std::map<std::pair<uint32_t, int>, CardPic> cache_;
  std::map<std::string, Texture> files_;
  std::map<std::string, std::string> skins_;  // 자리 → 고른 파일 이름
  uint64_t frame_ = 0;
  bool reload_ = false;
  PicDownloader* downloader_ = nullptr;
};

}  // namespace wxframe
