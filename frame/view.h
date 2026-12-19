#pragma once
#include <imgui.h>

#include <initializer_list>
#include <map>
#include <string>
#include <utility>
#include <vector>

#include <memory>
#include <set>

#include "deck_board.h"
#include "game.h"
#include "icon_text.h"
#include "online.h"
#include "pic_downloader.h"
#include "repo_manager.h"
#include "strings.h"
#include "updater.h"
#include "sounds.h"
#include "textures.h"

struct wxai;

namespace wxframe {

// 덱 에디터의 繭の部屋 표시 한 장(같은 이름 키마다)
struct EditorMayuMark {
  bool banned = false;
  int limit = 0;                  // 0 = 제한 없음
  std::vector<wx::Cid> partners;  // 同時使用 짝(같은 이름 키)
};

class App {
 public:
  explicit App(Textures& tex);
  ~App();
  void draw();
  // 시작 화면을 건너뛰고 지금 고른 덱으로 바로 시작(wx_frame --start)
  void pick_decks(const std::string& a, const std::string& b);  // --decks
  void quick_start();
  void dev_deck_edit(const std::string& deck);  // --deck-edit(화면 확인용)
  // 혼자 하기에서 P2를 AI가 맡는다(wx_frame --vs-ai, --start보다 먼저)
  void set_fixed_seed(uint64_t s) {
    seed_ = s;
    fixed_seed_ = true;
  }
  void set_ai_opponent(bool on) { ai_opponent_ = on; }
  void set_ai_spectate(bool on) { ai_opponent_ = ai_spectate_ = on; }  // P1도 AI(wx_frame --ai-vs-ai)
  // 확인용: 무작위 응답을 n번 넣는다(wx_frame --auto n)
  void auto_play(int n, uint64_t seed, uint32_t until_hint = 0);
  // 리플레이를 연다(wx_frame --replay 파일 [응답 수]). 파일 이름만 주면 replays/에서
  void open_replay(const std::string& file);
  void replay_steps(int n) {
    for (int i = 0; i < n && game_.replay_step(); ++i) {}
  }
  // 확인용: 127.0.0.1에만 방을 열고 게스트가 준비되면 바로 시작 / 바로 접속(wx_frame --host-local, --join)
  void dev_host(int port);
  void dev_join(const std::string& ip, int port);
  // 저장소 받기를 시작한다(config/configs.json). 화면 확인용 실행에서는 부르지 않는다
  void start_repos();
  bool wants_back() const { return game_.running() || screen_ == Screen::DeckEdit; }  // 폰의 뒤로 버튼을 화면이 쓴다(앱을 나가지 않는다)
  void set_safe_area(float top, float bottom) { safe_top_ = top, safe_bottom_ = bottom; }  // 펀치홀·내비게이션 바
  bool quit_requested() const { return quit_; }  // 업데이트 뒤 다시 시작
  // 화면 글꼴에 담을 글자(카드 DB의 이름·문장). 카드 DB를 다시 읽었으면 take_font_rebuild가 한 번 true
  std::string font_text() { return db_.all_text() + wxstr_all_text(); }
  bool take_font_rebuild() { return std::exchange(font_rebuild_, false); }
  void set_preview(uint32_t cid) {
    preview_cid_ = cid;
    preview_handle_ = 0;
  }

 private:
  // 대전 밖 화면: 메인 메뉴 → 혼자 하기 설정 / 덱 편집(deck_editor.cpp)
  enum class Screen { Menu, Solo, DeckEdit, Host, Join, Replay, Server };
  void draw_menu(ImVec2 size);
  // 저장소·그림 받기(repos_view.cpp): 메뉴의 저장소 칸, 토큰 입력 창
  void draw_repo_section();
  void draw_auth_popup();
  void open_auth(const std::string& key, const std::string& name, const std::string& message, bool manual);
  void apply_token(const std::string& key, const std::string& token);
  void draw_setup(ImVec2 size);
  // 리플레이(replay_view.cpp): 목록, 열기, 재생 조작
  void reload_replay_list();
  void draw_replay_list(ImVec2 size);
  void replay_tick();
  void draw_replay_controls(ImVec2 pos);
  void draw_deck_editor(ImVec2 size);
  // 온라인(lobby.cpp): 방 만들기·참가. 대전 중에도 프레임마다 poll
  void draw_host(ImVec2 size);
  void draw_join(ImVec2 size);
  // 전용 서버(docs/server-design.md 4): 서버 고르기 → 방 목록 → 만들기·들어가기·관전. 들어가면 방 화면
  void draw_server(ImVec2 size);
  void draw_host_form();  // LAN 배틀의 방 만들기 팝업
  void draw_room_rules();  // 방 규칙 칸(포맷·繭の部屋·덱 검사·시간 제한). 방 만들기·서버 방 만들기가 같이 쓴다
  std::unique_ptr<ServerBrowser> browser_;
  std::vector<ServerEntry> servers_;
  int server_sel_ = 0;           // servers_ 안의 고른 서버
  bool server_refresh_ = false;  // 다음 프레임에 방 목록을 받는다(들어올 때·서버를 바꿀 때)
  uint32_t server_pending_ = 0;  // 비밀번호를 묻는 중인 방
  bool server_pending_spectate_ = false;
  bool via_server_ = false;  // 지금 방이 전용 서버의 방(나가면 서버 화면으로)
  void draw_room(ImVec2 size);  // 방 대기 화면(방장·게스트·관전 공통)
  void draw_chat(float height); // 채팅 기록 + 입력(대기실)
  // 대전 화면 아래 줄의 채팅 창(YGOPro·CyanPro처럼 늘 떠 있다). 채팅과 스크립트 오류를 같이 보여 준다
  void draw_chat_bar(ImVec2 pos, ImVec2 size);
  void sync_chat();              // 새 채팅 줄·코어 오류를 chat_view_에 옮긴다
  bool chat_input(float width);  // 입력 줄. 보내면 true. 보낸 뒤에도 입력 칸에 포커스를 둔다
  void poll_online();
  bool online() const;  // 방을 열었거나 방에 접속한 상태
  void leave_online();  // 방 닫기·나가기
  bool deck_combo(const char* id, int& index);
  void reload_deck_list();
  // 덱 편집(deck_editor.cpp)
  void ed_toolbar();
  void ed_deck_area(bool solid);  // solid: 배경 그림이 있다(글자 줄 뒤를 불투명하게)
  void ed_search_panel();
  bool ed_query_box();
  void ed_filters();
  void ed_reset_filters();
  void ed_color_toggles();
  int ed_detail_count() const;  // 켜진 상세 필터 수
  void ed_result_list();
  void ed_dialogs();
  void ed_start_items(wx::Cid c);
  // 세로 화면(deck_portrait.cpp)
  void draw_deck_editor_portrait(ImVec2 size);
  void ed_tiles(bool lrig, int per_row);  // 덱: 같은 카드를 한 장으로 묶은 그림
  void ed_deck_pane(float w);              // 위쪽 덱 칸(두 줄, 넘치면 민다)
  void ed_find(float w, float h);         // 검색과 결과
  void ed_deck_full(float w, float h);    // 덱 칸을 화면 전체로 펼친 것
  std::vector<uint32_t> ed_lrig_types();  // 덱의 루리그 타입(한정 조건 맞추기)
  void ed_remove_one(wx::Cid cid);        // 그 카드의 마지막 한 장을 뺀다
  void ed_card_sheet(ImVec2 size);         // 누른 카드: 전문, 장수, 판본, 시작 루리그
  // 카드 그림 한 칸(장수 배지·금제 표시). 누르면 카드 창을 연다
  void ed_tile(wx::Cid cid, int print, int count, ImVec2 a, float w, bool stepper);
  // 아이콘 토글(검색 필터): 아이콘 토큰들을 깎은 판 안에 나란히. 켜면 강조색 테두리, 끄면 흐리게. 눌렸으면 true
  bool icon_toggle(const char* id, std::initializer_list<const char*> tokens, bool on, const char* tip, const char* fallback);
  void ed_load(int file);
  void ed_new();
  bool ed_save(const std::string& file_stem);
  void ed_add(wx::Cid cid, int print = 1);
  void ed_remove(bool lrig_side, size_t index);
  void ed_sort();
  void ed_refresh_results();
  void ed_build_lists();  // 필터 선택지(클래스·루리그 타입·디소나 카드군)
  void ed_card_grid(const char* id, std::vector<wx::Cid>& cards, bool lrig_side, int per_row);
  void ed_print_picker();  // 검색 결과 휠클릭: 그 카드의 판본 목록(누르면 그 판본으로 넣는다)
  void ed_print_strip();  // 카드 정보 패널: 고른 덱 카드의 판본 썸네일 줄(누르면 그 장의 판본이 바뀐다)
  void ed_fix_idx();      // 판본 목록 길이를 덱에 맞춘다
  void ed_validate();
  void ed_order(wxtest::DeckFile& d);         // 정렬 순서대로 늘어놓는다(정렬 버튼·덱 그림)
  bool ed_export_image(std::string& out_path);  // 덱 레시피 그림(deck_image.cpp). 저장한 경로
  void ed_image_dialog();                       // 덱 그림 저장 창(대표 카드, 글 칸)
  std::string ed_recipe_text();                 // 덱 레시피 글(이름·포맷·「장수 이름」)
  void ed_export_file();                        // 덱 파일을 고른 곳에 저장(PC)
  void board_open();    // 덱 게시판 창을 연다(첫 쪽을 받는다)
  void board_dialog();  // 덱 게시판 창(board_view.cpp): 목록·글 보기·쓰기
  void board_handle(const BoardClient::Result& r);
  void board_list(int page);
  void board_grid(const char* head, const std::vector<wx::Cid>& cards, bool lrig);  // 글의 덱 그림(보기만)
  // 繭の部屋: 에디터에서 고른 목록(없으면 nullptr), 카드의 금제 표시(없으면 nullptr), 카드 그림 왼쪽 위 배지
  const wxtest::MayuList* ed_mayu();
  const struct EditorMayuMark* ed_mark(wx::Cid cid);
  void ed_badge(ImDrawList* dl, ImVec2 a, float h, wx::Cid cid);
  void draw_pass(ImVec2 size);
  // AI와 대전(혼자 하기에서 P2를 AI가 맡는다, 설계 docs/ai-design.md 4절)
  bool ai_active() const { return (ai_[0].ai || ai_[1].ai) && !online(); }
  bool ai_spectating() const { return ai_[0].ai && ai_[1].ai && !online(); }  // 양쪽 AI(관전)
  // 지금 시점에서 사람이 답할 요청인가(AI 자리의 요청은 AI가 답한다)
  bool mine(const Request& r) const { return r.player == viewer_ && !(ai_active() && r.player <= 1 && ai_[r.player].ai); }
  void ai_start(int seat, const wxtest::DeckFile& deck, const std::string& deck_name);
  void ai_stop(int seat);
  void ai_stop();
  void ai_step();    // AI 차례면 잠깐 쉰 뒤 답한다
  void ai_answer();  // 지금 AI 요청에 바로 답한다
  void ai_undo();   // 되돌리기: 사람의 요청이 나올 때까지 되돌린다
  // 요청: 가운데 줄에 안내와 확정·끝내기 버튼, 장에서 못 고르는 것은 가운데 팝업
  void draw_bar_request(ImVec2 a, ImVec2 b);
  void draw_prompt();
  bool picks_ok() const;  // 지금 고른 카드로 확정할 수 있는가
  void confirm_picks();
  // 우클릭·Esc: 한 단계 물러난다(확인 창 → 행동 메뉴 → 배치 → 더미 창 → 고른 카드). 게임은 진행하지 않는다
  void back_out();
  void draw_skip_confirm();
  void draw_log();
  void draw_info_panel(ImVec2 pos, ImVec2 size);
  void draw_card_info();
  // 카드 정보 패널의 칩(클래스·루리그 타입). state 0 보통, 1 잃음, 2 얻음. 줄이 넘치면 row_l부터 다음 줄, 마지막 줄 가운데 y
  struct Chip {
    std::string label;
    int state = 0;
  };
  float draw_chips(ImDrawList* dl, ImVec2 at, const std::vector<Chip>& chips, float row_l, float row_r);
  void draw_settings();
  // 장(field.cpp)
  struct CardOpt {
    bool lrig_back = false;  // 뒷면이면 루리그 덱 뒷면
    bool rot = false;        // 다운이 아니어도 가로로(라이프 클로스)
    bool stats = false;      // 파워 표시(장의 시그니)
    float hit = 0;           // 겹쳐 놓은 카드는 보이는 부분(hit 길이)만 누를 수 있게
    ImVec2 dir{1, 0};        // 다음 카드가 놓이는 화면 방향. 보이는 부분은 그 반대쪽
    bool from_start = false; // 가운데가 아니라 span 시작점부터 늘어놓는다(에나)
  };
  void draw_field(ImVec2 pos, ImVec2 size);
  void draw_middle_bar(ImVec2 a, ImVec2 b);
  // 세로 화면(portrait.cpp, 폰). 창이 세로로 길면 이 배치를 쓴다
  bool portrait() const;
  float px(float v) const;  // 픽셀로 적은 크기: 세로 화면에서는 글꼴 배율만큼 키운다(화면 폭의 90%까지)
  // 세로 화면에서 손가락에 맞춘 것들. PC에서는 ImGui의 것과 같다
  bool row(const char* label, bool selected = false, int flags = 0);                        // Selectable, 줄을 높게
  bool combo(const char* label, int* current, const char* const items[], int count);         // Combo, 줄을 높게
  bool small_button(const char* label);                                                     // SmallButton, 세로 화면은 보통 버튼
  void flow(const char* next);  // SameLine. 다음 버튼·체크 칸(next 글자)이 화면을 넘으면 줄을 바꾼다
  void draw_battle_portrait(ImVec2 size);
  void portrait_side(int p, ImVec2 origin, const float (&rows)[4], float U);
  void portrait_camera(ImVec2 a, ImVec2 b, float U);  // 카메라 창(설정 camera_)
  void portrait_pile(int p, const char* name, ImVec2 a, ImVec2 b, bool lrig_back);
  void portrait_hand(int p, ImVec2 a, ImVec2 b);
  void portrait_card_strip(ImVec2 a, ImVec2 b);
  void open_sheet();
  bool item_hovered() const;  // 손가락을 뗀 자리는 올려 둔 것으로 치지 않는 IsItemHovered
  void draw_sheet(ImVec2 pos, ImVec2 size);
  void touch_scroll();
  void glow_rect(ImVec2 a, ImVec2 b, bool select);  // 고를 수 있음(select)·행동할 수 있음 테두리
  void draw_side(int p, ImVec2 mid, float s, float cw);
  void player_panel(int p, ImVec2 lo, ImVec2 hi, int life);
  void cost_icons(const char* label, const std::string& cost, uint8_t card_color);
  static float icon_count(ImDrawList* dl, float right, float bottom, float size, const std::string& num, bool draw = true);
  std::string player_name(int p) const;
  std::string player_avatar(int p) const;  // 그 자리의 프사 파일 이름(온라인은 방 상태, 혼자 하기는 내 자리만)
  void draw_avatar(ImDrawList* dl, const std::string& file, ImVec2 a, ImVec2 b);  // 없거나 못 읽으면 아무것도 안 그린다
  // SD 캐릭터(sd/의 그림): 칸 안에 비율 그대로, 아래에 맞춘다(가로는 align 0 왼쪽 ~ 1 오른쪽). 그린 사각형(못 그리면 a==b)
  std::pair<ImVec2, ImVec2> draw_sd(ImDrawList* dl, const std::string& file, ImVec2 a, ImVec2 b, float align = 0.5f);
  void draw_speech();  // SD 캐릭터와 말풍선(장 위에, 양쪽 draw_side 뒤)
  // 어시스턴트 대사: sd/dialogue/<그림 이름>.txt의 「key = 문장」에서 {이름}·{이름|조사}를 채운 것. 그 key가 없으면 빈 문자열
  std::string dialogue(const std::string& key, const std::vector<std::pair<std::string, std::string>>& args);
  bool pick_picture(const char* id, const char* folder, std::string& cur, bool sd);  // 설정의 그림 고르기 칸. 바뀌면 true
  void field_slot(int p, const char* name, ImVec2 c, float cw, ImVec2 cell = {});  // cell: 칸 크기(없으면 정사각형)
  void pile(int p, const char* name, ImVec2 c, float cw, bool lrig_back);
  void card_row(const std::vector<uint32_t>& cards, ImVec2 c, float span, float w, const CardOpt& opt);
  void zone_button(int p, const char* name, ImVec2 c);
  void card_widget(uint32_t handle, ImVec2 c, float w, const CardOpt& opt);
  void draw_card_face(const wx_card_info& c, ImVec2 ctr, float w, bool rot, bool lrig_back);
  // ang: 시계 방향 라디안(날아가는 카드)
  void draw_card_face(ImDrawList* dl, const wx_card_info& c, ImVec2 ctr, float w, float ang, bool lrig_back);
  void draw_zone_window();
  void draw_host_window();  // 붙은 카드·밑의 카드
  void draw_exit_button(ImVec2 right_top);  // 새 대전·나가기·방으로(장 오른쪽 위)
  // 대전이 끝나고 2초 뒤: 결과 + 리플레이 저장(이름) / 저장 안 함 → 방(온라인)·설정 화면으로(docs/server-design.md 6)
  void draw_end_dialog();
  int my_seat() const;  // 항복할 수 있는 내 자리(대전자가 아니면 -1)
  void surrender_now();  // 내 자리 항복(게스트는 방장에게 보낸다)
  void end_battle();  // 끝난 대전에서 나가기: 방장은 방으로, 게스트는 방 화면으로(접속 유지), 혼자 하기는 설정 화면으로
  int end_state_ = 0;  // 0 대전 중·없음, 1 끝나고 기다림, 2 창을 띄움
  double end_at_ = 0;
  char end_name_[128] = "";
  std::string end_error_;
  void draw_action_menu();
  void draw_ability_picker();
  // 이 카드를 눌러 발동할 수 있는 【起】: 자기 것 + 이 카드가 다른 카드에게 준 것(키가 센터 루리그에게 준 능력 등)
  std::vector<ReqOption> ability_options(uint32_t handle);
  bool text_button(const char* id, const std::string& text, float width);  // 문장 전체가 버튼(아이콘, 줄바꿈)
  void draw_drag();  // 끌어서 내는 중인 시그니
  void toggle_pick(uint32_t handle);
  void click_pick(uint32_t handle);  // 후보 카드를 눌렀다(더블클릭이면 확정)
  // 지금 행동 요청에서 이 카드로 할 수 있는 행동
  std::vector<ReqOption> card_actions(uint32_t handle) const;
  // 존 선택 요청에서 이 존을 고를 수 있으면 응답 값, 아니면 -1
  int zone_choice(int zone) const;
  // 장 화면에서 바로 보이는 카드인가(아니면 요청 창에 그림으로 늘어놓는다)
  bool shown_on_field(uint32_t handle);
  void close_piles(uint32_t handle);  // 이 카드가 펼친 더미·아래 카드 창의 것이면 그 창을 닫는다
  void draw_thumbs(const std::vector<uint32_t>& cards, float w);
  // 요청 창의 카드(선택지·요청의 출처): 그림만, 누르면 true. 마우스를 올리면 왼쪽에 전문
  bool option_card(uint32_t handle, float w);
  void source_label(uint32_t handle);  // 「카드 이름」 글자. 마우스를 올리면 왼쪽에 전문
  // 아이콘 토큰을 그림으로 바꿔 width 폭에서 줄바꿈해 그린다. draw가 거짓이면 크기만 잰다
  ImVec2 rich_text_at(ImDrawList* dl, ImVec2 pos, const std::string& text, float width, ImU32 col, bool draw = true);
  // 지금 커서 자리에 그리고 커서를 넘긴다. width <= 0이면 남은 폭
  void rich_text(const std::string& text, float width = 0, ImU32 col = 0);
  // 존에 걸린 효과(3.46) 한 줄씩: 능력 글과 그 카드
  void zone_effect_lines(uint16_t z, float width);
  // 효과 설명 문장(없으면 아무것도 안 그린다). width 폭에서 줄바꿈
  void desc_text(uint32_t desc, float width);
  // 연출(field.cpp): 선공 코인토스, 발동한 카드 그림, 장의 발동 카드 반짝임
  void update_fx();
  void draw_fx();
  // 이동 연출(field.cpp): 화면 재생 줄에서 이동을 꺼내 카드를 원래 자리 → 새 자리로 날린다
  struct Spot {
    ImVec2 c;
    float w = 0, ang = 0;
  };
  struct Flight {
    uint32_t handle = 0;  // 새 handle
    uint16_t to = 0xFFFF;
    Spot from;
    bool lrig_back = false;
    double t0 = 0;
    const char* sound = nullptr;  // 출발할 때 틀 효과음(틀면 비운다)
  };
  void update_moves();
  void draw_moves();
  bool in_flight(uint32_t handle) const;  // 날아오는 중(도착하기 전에는 자리에 그리지 않는다)
  void note_card(uint32_t handle, ImVec2 c, float w, bool rot);
  void note_zone(int zone, ImVec2 c, float w, bool rot);
  float fly_time() const;
  // 화면 설정(config/settings.json): 그림 자리·이동 연출. 메뉴의 「설정」 창과 대전 중 설정 탭
  void load_settings();
  void save_settings();
  void draw_display_settings();
  bool draw_sound_settings();  // 바뀌었으면 true
  void update_bgm();           // 매 프레임: 지금 상황(메뉴·덱 편집·배틀 보통/유리/불리)의 BGM 폴더
  bool draw_player_settings();  // 설정 「플레이어」: 닉네임·프사. 바뀌었으면 true
  void draw_menu_bg(ImVec2 size);
  // 화면 그림(자리 slot)을 배경에 pos·size를 덮도록 잘라 붙이고 dim만큼 어둡게 덮는다. 그림이 없으면 false
  bool draw_skin_bg(const char* slot, ImVec2 pos, ImVec2 size, int dim);
  bool selectable(uint32_t handle) const;
  std::string action_label(const ReqOption& o);

  Textures& tex_;
  Sounds sounds_;  // 효과음·BGM(sounds/)
  const char* bgm_battle_ = "normal";  // 배틀 BGM: normal → 라이프 2장 이하에 처음 들어간 쪽(advantage·disadvantage)
  bool bgm_low_[2] = {};               // 나·상대 라이프가 2장 이하에 들어간 적이 있다(한 번만 바꾼다)
  IconMap icons_;  // 카드 텍스트의 아이콘 토큰 → 그림(데이터 폴더의 icons/icons.json)
  Screen screen_ = Screen::Menu;
  wxtest::CardDb db_;
  Game game_;
  std::vector<std::string> decks_;
  int deck_[2] = {0, 0};
  uint64_t seed_ = 1;
  std::vector<std::string> replays_;  // replays/의 파일(최근 것부터)
  int replay_sel_ = -1;
  std::string replay_error_;
  bool replay_auto_ = false;
  float replay_delay_ = 0.6f;
  double replay_last_ = 0;
  bool fixed_seed_ = false;  // 끄면 대전마다 무작위 시드(쓴 시드는 seed_에 남아 다음에 고정할 수 있다)
  bool practice_ = true;
  bool pass_screen_ = true;
  bool ai_opponent_ = false;  // 혼자 하기: P2를 AI가 맡는다
  float ai_delay_ = 0.6f;     // AI가 답하기 전에 쉬는 시간(초). 행동이 보이게
  bool ai_spectate_ = false;  // P1도 AI(AI끼리 두는 걸 본다)
  bool ai_paused_ = false;    // 관전 중 일시정지
  bool ai_explain_ = false;   // AI가 답할 때마다 후보별 점수 나눔을 채팅에(판단 보기)
  static constexpr int kAiSeat = 1;
  struct AiSeat {
    wxai* ai = nullptr;
    std::vector<uint32_t> deck;
    std::string weights, executor, name, card_values, action_tags, action_model, policy;
  };
  AiSeat ai_[2];
  void ai_explain(int seat, const Request& r);  // 방금 낸 답의 판단 보기 한 줄
  uint32_t ai_serial_ = 0;
  double ai_t0_ = 0;
  bool follow_ = true;
  bool auto_confirm_ = true;  // 장 수가 정해진 선택은 다 고르면 바로 확정
  int viewer_ = 0;
  int pass_to_ = -1;
  std::vector<uint32_t> picks_;  // 고른 순서대로
  std::string error_;
  size_t last_log_size_ = 0;
  uint32_t preview_cid_ = 0;     // 마지막으로 마우스를 올린 카드
  // 미리보기 판본: preview_idx_cid_가 preview_cid_와 같을 때만 쓴다(덱 에디터). 아니면 기본 그림
  int preview_idx_ = 1;
  uint32_t preview_idx_cid_ = 0;
  uint32_t preview_handle_ = 0;  // 그 카드가 장에 있으면 지금 값을 같이 보여 준다
  bool skip_confirm_ = false;    // 그로우할 수 있는데 안 고르고 넘어가려 한다: 확인 창
  // 더블클릭: 같은 요청에서 첫 클릭으로 고른 카드를 한 번 더 누르면 확정한다
  uint32_t click_handle_ = 0, click_serial_ = 0;
  bool click_added_ = false;
  bool confirm_requested_ = false;
  bool prompt_collapsed_ = false;  // 선택 창을 접었다(장을 보려고). 새 요청이 오면 펼친다
  uint32_t prompt_serial_ = 0;
  bool prompt_needed_ = false;     // 이번 요청에 선택 창이 있다(가운데 줄의 펼치기 버튼)
  char announce_[64] = "";       // 카드명 선언 검색어
  uint32_t open_host_ = 0;       // 붙은 카드·밑의 카드를 펼쳐 보는 카드
  bool host_focus_ = false;
  int open_zone_ = -1;           // 펼쳐 보는 더미(트래시 등)
  float prompt_top_ = 0;         // 선택 창의 위 y와 그린 프레임(세로 화면: 가린 카드 줄을 그 위로 옮긴다)
  int prompt_top_frame_ = -10;
  uint32_t strip_cid_ = 0;       // 카드 줄에 보이는 카드(바뀌면 처음부터)
  bool zone_focus_ = false;      // 더미를 눌렀다: 그 창을 맨 앞으로
  uint32_t menu_handle_ = 0;     // 행동 메뉴를 띄운 카드
  uint32_t ability_handle_ = 0;  // 【起】 능력 고르기 창을 띄운 카드
  static constexpr uint32_t kPlayerAbility = 0xFFFFFFFFu;  // 카드가 아닌 플레이어가 얻은 【起】(행동의 handle 0, 플레이어 칸에서 누른다)
  uint32_t place_handle_ = 0;    // 내려고 누른 시그니. 빛나는 존을 누르면 낸다
  uint32_t drag_handle_ = 0;     // 끌고 있는 시그니(place_handle_과 같다). 존에 놓으면 낸다
  int prompt_frame_ = 0;         // 선택 창의 요청이 바뀐 프레임(창 자리를 다시 잡는다)
  ImVec2 menu_pos_;
  int menu_frame_ = 0;
  ImVec2 field_center_;  // 가운데 팝업을 처음 띄울 자리
  ImVec2 field_min_, field_max_;  // 장 창의 화면 사각형(연출 위치)
  int fx_mode_ = 1;  // 발동한 카드 그림: 0 끔, 1 상대 것만, 2 전부. 장 카드의 반짝임은 늘 한다
  double coin_t0_ = -1;  // 코인토스 시작 시각(없으면 음수)
  int coin_first_ = -1;
  struct Flash {
    uint32_t cid = 0;
    int print = 1;
    int who = -1;
    double t0 = -1;
  };
  Flash flash_;
  std::map<uint32_t, double> glow_until_;  // 발동한 카드 handle → 반짝임이 끝나는 시각
  std::map<uint32_t, double> target_until_;  // 효과의 대상이 된 카드 handle → 깜빡임이 끝나는 시각(MSG_CHOICE)
  int choice_mode_ = 1;  // 모드·선언 알림 팝업: 0 끔, 1 상대 것만, 2 전부. 대상 깜빡임은 늘 한다
  struct Toast {
    int who = -1;
    uint32_t cid = 0;  // 그 효과의 카드(모르면 0)
    std::string body;  // 고른 모드 문장·선언
    double t0 = 0;
    bool said = false;  // 대사 파일의 문장(말풍선에 「나·상대 · 카드」 머리를 붙이지 않는다)
  };
  std::vector<Toast> toasts_;  // 알아서 사라지는 알림(위가 오래된 것)
  // SD 캐릭터 말풍선: 양쪽의 대상 지정·모드·선언(MSG_CHOICE)을 한 말풍선에 쌓는다(위가 오래된 것).
  // SD 캐릭터를 골랐으면 toasts_ 대신 여기로
  std::vector<Toast> speech_;
  std::map<std::string, std::string> dialogue_;  // 지금 어시스턴트의 대사(key → 문장)
  std::string dialogue_for_ = "-";               // dialogue_를 읽은 sd_
  float safe_top_ = 0, safe_bottom_ = 0;
  bool sheet_open_ = false, sheet_focus_ = false;  // 세로 화면의 전문·로그·설정 창
  int hover_frame_ = -1;                           // 카드 위에 있었던 마지막 프레임(길게 누르기)
  ImGuiID drag_window_ = 0;                        // 손가락으로 끄는 창
  bool dragging_ = false, drag_x_ = false;
  bool fling_ = false, fling_caught_ = false;      // 손을 뗀 뒤 미끄러지는 중, 그걸 눌러서 세웠다
  float fling_v_ = 0;                              // 초당 픽셀
  int skin_pick_ = -1;                           // 설정 「화면」: 그림을 고르는 창의 자리(kSkins 번호)
  ImVec2 sd_lo_, sd_hi_;  // 이번 프레임 SD 캐릭터 칸(내 쪽 draw_side가 채운다)
  float sd_align_ = 0.0f;  // 칸 안 가로 위치(바깥쪽)
  std::map<uint32_t, Spot> card_spot_, card_spot_prev_;  // 이번·지난 프레임에 그린 카드 자리
  std::map<int, Spot> zone_spot_, zone_spot_prev_;       // 존 자리(더미·칸·패 줄 가운데)
  int spot_frame_ = -1;  // 장을 마지막으로 그린 프레임
  std::vector<Flight> flights_;
  bool move_anim_ = true;
  bool show_cid_ = false;  // 카드 코드번호(cid) 표시(설정 「화면」)
  // 폰 대전 화면 카메라(실험, docs/mobile-camera.md): 장을 크게 그리고 고를 카드 쪽으로 움직인다
  bool camera_ = false;
  std::string cam_key_;           // 마지막으로 목표를 정한 요청
  bool cam_follow_ = false;       // 목표로 움직이는 중(끌면 멈춘다)
  bool cam_retarget_ = true;      // 다음 프레임에 목표를 다시 정한다
  ImVec2 cam_target_{0, 0};       // 목표 스크롤
  std::string lang_ = "ko";  // 고른 표시 언어(설정 「화면」). 지금 쓰는 언어는 db_.language()(다시 켜면 바뀐다)
  int move_speed_ = 100;  // %
  bool settings_open_ = false;
  bool field_bg_ = false;  // 이번 프레임 장 배경 그림(bg)을 장·채팅 뒤에 깔았다(두 창 바탕을 비운다)

  // 온라인
  std::unique_ptr<OnlineHost> host_;
  std::unique_ptr<OnlineGuest> guest_;
  char nick_[64] = {};  // 설정 「플레이어」 탭(config/settings.json의 nickname). 비어 있으면 로비가 기본 이름(「플레이어」)을 넣는다
  std::string avatar_;  // 프사: 데이터 폴더 avatars/의 파일 이름(비면 없음). 온라인에는 이름만 보낸다
  std::string sd_;      // SD 캐릭터: 데이터 폴더 sd/의 파일 이름(내 쪽에만 선다). 이 PC에서만 쓴다(보내지 않음)
  char ip_[64] = "127.0.0.1";
  char room_name_[64] = "";
  char password_[64] = "";
  // 방 만들기 규칙: 포맷(0 자유, 1 디바, 2 키, 3 올스타), 繭の部屋 목록 id(빈 = 없음, 처음엔 공식 최신), 덱 검사
  int room_format_ = 0;
  std::string room_mayu_;
  bool room_mayu_set_ = false, room_check_ = true, room_time_ = false;
  char chat_input_[256] = "";
  struct ChatEntry {
    std::string name, text;
    bool error = false;  // 코어·스크립트 오류
    int count = 1;       // 같은 오류가 연달아 나온 횟수(카드 장수만큼 반복되는 스크립트 오류)
  };
  std::vector<ChatEntry> chat_view_;
  uint64_t chat_seen_ = 0;     // 온라인 채팅에서 옮긴 줄 수(chat_count 기준)
  size_t error_seen_ = 0;      // 대전 로그에서 옮긴 오류 줄 수
  bool chat_refocus_ = false;  // 다음 프레임에 입력 칸에 포커스(보낸 뒤·Enter)
  bool join_spectate_ = false;
  std::unique_ptr<LanFinder> finder_;
  int port_ = kDefaultPort;
  int online_deck_ = 0;
  std::string online_error_;
  bool dev_auto_start_ = false;
  // 자동 업데이트
  RepoManager repos_;
  Updater updater_;
  bool quit_ = false;
  bool font_rebuild_ = false;  // 카드 DB를 다시 읽었다: 글꼴을 다시 만든다(main)
  bool repos_applied_ = false;
  std::string update_url_, repo_notice_;
  std::vector<RepoConfig> repo_cfgs_;
  std::vector<std::pair<int, bool>> repo_queue_;  // 다시 받을 저장소(번호, 지우고 새로)
  PicDownloader pics_;
  // 덱 게시판(통신은 deck_board.cpp, 화면은 board_view.cpp)
  BoardClient board_client_;
  struct Board {
    enum Mode { List, Post, Write } mode = List;
    bool open = false;
    std::vector<BoardPost> posts;
    bool more = false;
    int page = 0, format = 0, sort = 0;  // format: 0 전부, 1~3 = kFormats[format-1] / sort: 0 최신, 1 추천
    char query[96] = "";
    BoardPost post;       // 열어 본 글
    wxtest::DeckFile deck;   // 그 글의 덱(정렬해 둔다)
    std::string deck_error;  // 덱을 읽지 못한 이유(모르는 카드 등)
    bool deleting = false;
    int edit_id = 0;      // 쓰기: 0 새 글, 그 밖은 고칠 글 번호
    bool replace_deck = false;  // 고칠 때 덱도 지금 덱으로
    int write_format = 0;
    char title[192] = "", author[64] = "", password[72] = "";
    std::vector<char> body = std::vector<char>(24001);  // 8000자(한글 3바이트)
    std::string message;
  } board_;
  std::set<std::string> auth_skip_;      // 다시 묻지 않기(config/auth_skip.json)
  std::set<std::string> auth_dismissed_;  // 이번 실행 동안 건너뛰기
  struct AuthPrompt {
    std::string key, name, message;
    bool manual = false;  // 메뉴의 「토큰」 버튼으로 열었다(토큰 지우기도 보인다)
    bool open = false;
    bool same_owner = true;  // 같은 주인의 다른 저장소(토큰이 없음·예전 토큰이 같음·거절됨)에도 쓴다(카드 DB·그림 저장소를 한 번에)
    char token[256] = "";
  } auth_;
  int fresh_confirm_ = -1;  // 지우고 새로 받을지 묻는 저장소
  // 방장 덱 검사 결과(덱을 바꿀 때만 다시 검사)
  int my_deck_cached_ = -1;
  wxtest::DeckFile my_deck_;
  bool my_deck_loaded_ = false;
  std::vector<std::string> my_deck_problems_;

  // 덱 편집 상태
  struct Editor {
    bool opened = false;  // 편집기를 한 번이라도 열었나(처음에만 첫 덱을 연다)
    int file = -1;  // decks_ 안의 번호(-1 = 새 덱, 아직 파일 없음)
    bool show_ai = false;  // 덱 목록에 AI 덱(AI_*, 「AI와 대전」 상대)도 보이기
    wxtest::DeckFile deck;
    bool dirty = false;
    char name[128] = "";
    char save_as[128] = "";
    std::string message;
    std::vector<std::string> problems;  // 덱 검증 결과
    // 검색
    char query[128] = "";
    int type = 0;     // kTypeFilters 번호
    int colors = 0;   // 색 비트(0 = 전부)
    int level_min = -1, level_max = -1;  // -1 = 제한 없음
    int power_min = -1, power_max = -1;
    int cost_min = -1, cost_max = -1;    // 에나 코스트 합계
    std::string signi_class;             // 시그니 클래스(빈 문자열 = 전부)
    uint32_t lrig_type = 0;              // 루리그 타입(0 = 전부)
    int64_t limit = -1;                  // 한정 조건: -1 전부, 0 한정 없음, 그 밖에는 루리그 타입 ID
    int life_burst = 0;                  // 0 전부, 1 있음, 2 없음
    bool guard = false;                  // 【ガード】만
    uint32_t timing = 0;                 // 사용 타이밍 비트 중 하나라도(0 = 전부)
    bool dissona = false;                // 디소나(카드군 「//ディソナ」)만
    int sort = 0;                        // 0 번호, 1 레벨, 2 파워, 3 코스트, 4 이름
    int pool = -1;  // 검색 포맷: kFormats 번호(그 포맷에서 쓸 수 있는 카드만), -1 = 전부. 덱을 열거나 덱 포맷을 바꾸면 따라간다
    std::vector<wx::Cid> results;
    // 필터 선택지(DB를 처음 읽을 때 만든다)
    std::vector<std::string> class_list;
    std::vector<std::pair<uint32_t, std::string>> lrig_type_list;
    uint32_t dissona_set = 0;  // 「//ディソナ」 카드군 ID(lang 클래스 블록, 없으면 0)
    bool lists_ready = false;
    bool results_dirty = true;
    const char* ask = nullptr;  // 다음에 띄울 창("save_as"·"delete")
    // 세로 화면: 카드 창의 카드·판본, 덱 칸(0 접음, 1 두 줄, 2 화면 전체)과 거기 보이는 덱, 검색어를 치는 중(덱 칸을 잠깐 접는다),
    // 방금 넣은 카드(덱 칸에서 그 자리로 밀고 잠깐 빛낸다),
    // 장수를 건드린 카드(0장이 돼도 -·+를 남긴다: 잘못 빼도 바로 되돌리게)
    wx::Cid card = 0;
    int card_print = 1;
    int pane = 1;
    bool pane_lrig = false;
    bool typing = false, query_active = false;
    wx::Cid flash = 0;
    double flash_at = -10;
    bool flash_scroll = false;
    int jump = 0;  // 펼친 화면에서 옮겨 갈 곳(1 루리그, 2 메인)
    std::set<wx::Cid> touched;
    bool fit = true;                  // 덱의 루리그와 한정 조건이 안 맞는 카드를 검색에서 뺀다(세로 화면만)
    int fit_hidden = 0;               // 그래서 빠진 장수
    std::vector<uint32_t> fit_types;  // 결과를 만들 때의 루리그 타입
    int pending_file = -2;  // 저장 안 한 변경이 있을 때 넘어가려는 덱(-2 = 없음)
    uint32_t start_menu = 0;  // 시작 루리그 메뉴를 띄운 카드
    int sel = -1;             // 판본을 고를 덱 카드(자리). -1 = 없음
    bool sel_lrig = false;    // sel이 루리그 덱 자리인가
    wx::Cid pick_cid = 0;     // 판본 목록 팝업을 띄운 검색 결과 카드
    // 繭の部屋: 고른 목록 id(빈 = 없음, 처음엔 공식 최신), 검색 필터(0 전부, 1 금제 카드 전부, 2 사용 금지, 3 장수 제한, 4 同時使用),
    // 같은 이름 키 → 표시(목록·덱 포맷이 바뀌면 다시 만든다)
    std::string mayu_id;
    bool mayu_set = false;
    int mayu_filter = 0;
    std::map<wx::Cid, EditorMayuMark> mayu_marks;
    std::string mayu_marks_key = "*";  // 처음엔 어떤 목록|포맷과도 다르게
    // 덱 그림: 대표 카드(0 = 시작 센터), 이름 오른쪽 글 칸(0 없음, 1 덱 레시피, 2 직접 쓴 글)
    wx::Cid img_hero = 0;
    int img_text = 1;
    char img_note[1024] = "";
  } ed_;
};

}  // namespace wxframe
