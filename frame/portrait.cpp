// 세로 화면(폰)의 대전 화면. 칸·카드·요청 처리는 field.cpp·view.cpp의 것을 그대로 쓰고 배치만 다르다.
// 시안 1080×2190을 기준으로 길이를 정하고(u_), 화면에 맞춰 같은 비율로 줄인다.
//
//   상대 정보·패 / 에나 / 라이프·루리그 덱·루리그 트래시·제외 / 루리그 줄 / 시그니 줄
//   턴·페이즈
//   시그니 줄 / 루리그 줄 / 라이프… / 에나 / 내 정보
//   고른 카드(누르면 전문) / 요청(안내·버튼) / 패
//
// 장 다섯 칸(내 쪽 왼쪽부터): 키(치어 존을 쓴 뒤에는 치어 존) | 시그니 셋 | 덱,  체크 | 루리그 셋 | 트래시.
// 상대 쪽은 좌우도 뒤집는다(정면이 맞게)
#include <imgui.h>
#include <imgui_internal.h>

#include <algorithm>
#include <cfloat>
#include <map>
#include <string>

#include "theme.h"
#include "view.h"

namespace wxframe {

namespace {

constexpr float kRatio = 88.0f / 63.0f;
constexpr float kGap = 8, kSideW = 150, kSlotW = 240;
constexpr float kOppBar = 96, kRow = 96, kMid = 100, kMyBar = 72, kCard = 150, kReq = 172, kHand = 230;
constexpr float kTotalW = 1080;
constexpr float kTotalH = kOppBar + kMid + kMyBar + kCard + kReq + kHand + 4 * kRow + 4 * kSlotW + 15 * kGap;
// 카메라(docs/mobile-camera.md): 장을 화면 폭보다 이만큼 크게. 1.35면 가운데 세 칸이 폭에 들어간다
constexpr float kZoom = 1.35f;

const ImU32 kFill = IM_COL32(28, 32, 44, 220), kLine = IM_COL32(90, 100, 130, 170);
const ImU32 kText = IM_COL32(220, 224, 235, 255), kFaint = IM_COL32(120, 128, 150, 255);

ImVec2 center(ImVec2 a, ImVec2 b) { return ImVec2((a.x + b.x) / 2, (a.y + b.y) / 2); }

void cell(ImVec2 a, ImVec2 b) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  dl->AddRectFilled(a, b, kFill, 6.0f);
  dl->AddRect(a, b, kLine, 6.0f, 0, 1.5f);
}

}  // namespace

bool App::portrait() const {
  const ImVec2 d = ImGui::GetIO().DisplaySize;
  return d.y > d.x;
}

bool App::item_hovered() const {
  // 터치는 뗀 뒤에도 마지막 자리가 남는다. 창이 닫히면 그 밑의 카드로 미리보기가 바뀌므로, 누르는 동안과 떼는 순간만 친다
  return ImGui::IsItemHovered() && (!portrait() || ImGui::IsMouseDown(0) || ImGui::IsMouseReleased(0));
}

float App::px(float v) const { return portrait() ? std::min(v * theme::unit(), ImGui::GetIO().DisplaySize.x * 0.9f) : v; }

bool App::row(const char* label, bool selected, int flags) {
  return ImGui::Selectable(label, selected, flags, ImVec2(0, portrait() ? ImGui::GetFontSize() * 1.9f : 0));
}

bool App::combo(const char* label, int* current, const char* const items[], int count) {
  if (!portrait()) return ImGui::Combo(label, current, items, count);
  bool changed = false;
  if (!ImGui::BeginCombo(label, items[*current], ImGuiComboFlags_HeightLarge)) return false;
  for (int i = 0; i < count; ++i)
    if (row(items[i], i == *current) && i != *current) {
      *current = i;
      changed = true;
    }
  ImGui::EndCombo();
  return changed;
}

bool App::small_button(const char* label) { return portrait() ? ImGui::Button(label) : ImGui::SmallButton(label); }

void App::flow(const char* next) {
  ImGui::SameLine();
  const float w = ImGui::CalcTextSize(next, nullptr, true).x + ImGui::GetStyle().FramePadding.x * 2 + ImGui::GetStyle().WindowPadding.x;
  // 가로 화면은 지금 창(칸)의 오른쪽 끝에서
  const float right = portrait() ? ImGui::GetIO().DisplaySize.x * 0.98f : ImGui::GetWindowPos().x + ImGui::GetWindowContentRegionMax().x + ImGui::GetStyle().WindowPadding.x;
  if (ImGui::GetCursorScreenPos().x + w > right) ImGui::NewLine();
}

// 루리그 덱·루리그 트래시·제외 같은 낮은 칸: 맨 위 카드를 작게, 옆에 이름과 장 수. 칸 전체를 눌러 펼친다
void App::portrait_pile(int p, const char* name, ImVec2 a, ImVec2 b, bool lrig_back) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const int z = game_.zone(static_cast<uint8_t>(p), name);
  const auto cards = game_.zone_cards(viewer_, z);
  cell(a, b);
  const float h = (b.y - a.y) * 0.88f, w = h / kRatio, pad = (b.y - a.y - h) / 2;
  const ImVec2 c(a.x + pad + w / 2, (a.y + b.y) / 2);
  note_zone(z, c, w, false);
  auto top = cards.rbegin();
  while (top != cards.rend() && in_flight(*top)) ++top;
  float x = a.x + pad * 2;
  if (top != cards.rend()) {
    wx_card_info info = game_.card(viewer_, *top);
    if (lrig_back) info.known = 0;
    draw_card_face(info, c, w, false, lrig_back);
    x = c.x + w / 2 + pad;
  }
  const std::string label = zone_label(name) + "\n" + std::to_string(cards.size());
  const float fs = ImGui::GetFontSize() * 0.72f;
  const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, b.x - x - 2, label.c_str());
  dl->AddText(ImGui::GetFont(), fs, ImVec2(x + 2, (a.y + b.y - ts.y) / 2), cards.empty() ? kFaint : kText, label.c_str(), nullptr,
              b.x - x - 2);
  bool can = false, act = false, known = false;
  for (uint32_t hd : cards) {
    can |= selectable(hd);
    act |= !card_actions(hd).empty();
    known |= game_.card(viewer_, hd).known != 0;
  }
  if (can || act) glow_rect(a, b, can);
  ImGui::SetCursorScreenPos(a);
  ImGui::PushID(name);
  if (ImGui::InvisibleButton("pile", ImVec2(b.x - a.x, b.y - a.y)) && (known || can || act)) {
    open_zone_ = z;
    zone_focus_ = true;
  }
  ImGui::PopID();
}

// 한쪽의 장. rows: 시그니·루리그·라이프·에나 줄의 위 y. U: 시안 1 = 화면 몇 픽셀
void App::portrait_side(int p, ImVec2 origin, const float (&rows)[4], float U) {
  ImGui::PushID(p);
  const bool me = p == viewer_;
  const float S = kSlotW * U, side = kSideW * U, g = kGap * U, row = kRow * U, W = kTotalW * U;
  const float total = 2 * side + 3 * S + 4 * g, x0 = origin.x + (W - total) / 2;
  // 열 0~4의 왼쪽 끝(내 쪽 기준, 상대는 거울)
  auto col = [&](int i) {
    const int k = me ? i : 4 - i;
    return k == 0 ? x0 : k == 4 ? x0 + total - side : x0 + side + g + (k - 1) * (S + g);
  };
  const FieldModel& m = game_.model(viewer_);
  const float y_signi = rows[0], y_lrig = rows[1], y_life = rows[2], y_ena = rows[3], cw = S / 1.4f;
  auto slot = [&](const char* name, int c, float y) { field_slot(p, name, ImVec2(col(c) + S / 2, y + S / 2), cw); };
  const ImVec2 tall(side, S), half(side, (S - g) / 2);

  // 치어 존은 그 플레이어가 처음 쓴 뒤부터. 키는 체크 칸을 나눠 쓴다
  const float xl = col(0) + side / 2;
  const float near_y = y_lrig + half.y / 2, far_y = y_lrig + S - half.y / 2;  // 화면 위·아래 반 칸
  if (m.used(p, FieldModel::kUsedCheer)) {
    field_slot(p, "cheer", ImVec2(xl, y_signi + S / 2), side * 0.94f, tall);
    field_slot(p, "key", ImVec2(xl, me ? near_y : far_y), half.y * 0.96f / kRatio, half);
    pile(p, "check", ImVec2(xl, me ? far_y : near_y), half.y * 0.96f / kRatio, false);
  } else {
    field_slot(p, "key", ImVec2(xl, y_signi + S / 2), side * 0.94f, tall);
    pile(p, "check", ImVec2(xl, y_lrig + S / 2), side * 0.94f, false);
  }
  slot("signi_left", 1, y_signi);
  slot("signi_center", 2, y_signi);
  slot("signi_right", 3, y_signi);
  slot("lrig_assist_left", 1, y_lrig);
  slot("lrig_center", 2, y_lrig);
  slot("lrig_assist_right", 3, y_lrig);
  const float xr = col(4) + side / 2;
  pile(p, "main_deck", ImVec2(xr, y_signi + S / 2), side * 0.94f, false);
  pile(p, "trash", ImVec2(xr, y_lrig + S / 2), side * 0.94f, false);

  ImDrawList* dl = ImGui::GetWindowDrawList();
  const float fs = ImGui::GetFontSize() * 0.72f, card_w = row * 0.86f, label_w = fs * 3.2f;
  auto label = [&](float y, const std::string& s) {
    const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, s.c_str());
    dl->AddText(ImGui::GetFont(), fs, ImVec2(x0 + g, y + (row - ts.y) / 2), kFaint, s.c_str());
  };
  // 가로로 눕힌 카드 줄. 왼쪽부터 놓고 넘치면 겹친다
  auto lying = [&](const char* name, float y, float right, const char* text) {
    const int z = game_.zone(static_cast<uint8_t>(p), name);
    const auto cards = game_.zone_cards(viewer_, z);
    cell(ImVec2(x0, y), ImVec2(right, y + row));
    label(y, std::string(text) + "\n" + std::to_string(cards.size()));
    const float l = x0 + label_w, span = right - g - l;
    const ImVec2 c(l + span / 2, y + row / 2);
    CardOpt o;
    o.rot = true;
    o.from_start = true;
    note_zone(z, c, card_w, true);
    card_row(cards, c, span, card_w, o);
  };
  lying("ena", y_ena, x0 + total, wxstr(1152));
  const float life_r = x0 + total * 0.42f;
  lying("life_cloth", y_life, life_r, wxstr(1150));
  // 나머지 더미. 【ビート】·루리그 존의 뒷면 카드는 처음 쓴 뒤부터
  std::vector<const char*> small{"lrig_deck", "lrig_trash", "exclude"};
  if (m.used(p, FieldModel::kUsedBeat)) small.push_back("beat");
  if (m.used(p, FieldModel::kUsedLrigFaceDown)) small.push_back("lrig_facedown");
  const float n = static_cast<float>(small.size()), sw = (x0 + total - life_r - g * n) / n;
  for (size_t i = 0; i < small.size(); ++i) {
    const float x = life_r + g + static_cast<float>(i) * (sw + g);
    portrait_pile(p, small[i], ImVec2(x, y_life), ImVec2(x + sw, y_life + row), std::string(small[i]) == "lrig_deck");
  }
  ImGui::PopID();
}

// 고른 카드: 작은 그림·이름·수치와 전문. 전문은 손가락으로 밀어 읽고, 누르면 전문 창
void App::portrait_card_strip(ImVec2 a, ImVec2 b) {
  cell(a, b);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const float fs = ImGui::GetFontSize(), pad = fs * 0.2f, h = b.y - a.y - pad * 2, w = h / kRatio;
  if (!preview_cid_) {
    dl->AddText(ImVec2(a.x + fs * 0.6f, (a.y + b.y - fs) / 2), kFaint, wxstr(1652));
    return;
  }
  if (const Texture& t = tex_.card(preview_cid_, preview_idx_cid_ == preview_cid_ ? preview_idx_ : 1); t.id)
    dl->AddImage(t.id, ImVec2(a.x + pad, a.y + pad), ImVec2(a.x + pad + w, a.y + pad + h));
  const auto t = game_.db().text_of(preview_cid_);
  wx::CardData d;
  game_.db().read(preview_cid_, d);
  std::string head = t.name;
  // 장에 있는 카드면 지금 값
  int level = static_cast<int>(d.level), power = static_cast<int>(d.power);
  if (preview_handle_)
    if (const wx_card_info now = game_.card(viewer_, preview_handle_); now.known && now.cid == preview_cid_) {
      level = static_cast<int>(now.level);
      power = static_cast<int>(now.power);
    }
  if (d.type & (wx::TYPE_SIGNI | wx::TYPE_RESONA)) head += "  LV " + std::to_string(level) + "  POW " + std::to_string(power);
  else if (d.type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG)) head += "  LV " + std::to_string(level);
  const float x = a.x + pad * 2 + w, tw = b.x - x - fs * 1.4f, ty = a.y + pad + fs * 1.2f;
  const float hs = std::min(fs, fs * tw / std::max(1.0f, ImGui::CalcTextSize(head.c_str()).x));
  dl->AddText(ImGui::GetFont(), hs, ImVec2(x, a.y + pad), IM_COL32_WHITE, head.c_str());
  dl->AddText(ImVec2(b.x - fs * 1.2f, a.y + pad), kFaint, "▶");
  ImGui::SetCursorScreenPos(a);
  if (ImGui::InvisibleButton("##strip", ImVec2(b.x - a.x, ty - a.y))) open_sheet();
  ImGui::SetCursorScreenPos(ImVec2(a.x, ty));
  if (ImGui::InvisibleButton("##strip_pic", ImVec2(x - a.x, b.y - ty))) open_sheet();
  // 전문(능력과 라이프 버스트)
  std::string text = t.ability;
  if (!t.life_burst.empty()) text += (text.empty() ? "" : "\n") + t.life_burst;
  ImGui::SetCursorScreenPos(ImVec2(x, ty));
  ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(0, 0));
  ImGui::BeginChild("strip_text", ImVec2(b.x - x - pad, b.y - pad - ty), 0, ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoBackground);
  ImGui::PopStyleVar();
  if (strip_cid_ != preview_cid_) ImGui::SetScrollY(0);
  strip_cid_ = preview_cid_;
  const ImVec2 o = ImGui::GetCursorScreenPos();
  const ImVec2 ts = rich_text_at(ImGui::GetWindowDrawList(), o, text, tw, kText);
  if (ImGui::InvisibleButton("##text", ImVec2(tw, std::max(ts.y, ImGui::GetWindowHeight())))) open_sheet();
  if (const float max = ImGui::GetScrollMaxY(); max > 0) {  // 아래에 더 있다는 표시
    const ImVec2 p = ImGui::GetWindowPos();
    const float H = ImGui::GetWindowHeight(), bar = H * H / (H + max), by = p.y + (H - bar) * ImGui::GetScrollY() / max;
    const float bx = p.x + ImGui::GetWindowWidth() - fs * 0.45f;
    ImGui::GetWindowDrawList()->AddRectFilled(ImVec2(bx, by), ImVec2(bx + fs * 0.25f, by + bar), IM_COL32(130, 170, 230, 220), fs * 0.12f);
  }
  ImGui::EndChild();
}

void App::open_sheet() {
  sheet_open_ = true;
  sheet_focus_ = true;
}

// 전문·로그·설정 창(왼쪽 정보 패널을 화면에 크게) + 채팅 + 닫기·항복·새 대전
void App::draw_sheet(ImVec2 pos, ImVec2 size) {
  if (!sheet_open_) return;
  const float bar = ImGui::GetFrameHeight() + ImGui::GetFontSize();
  const float chat = online() || !chat_view_.empty() ? size.y * 0.2f : 0;
  const float info = size.y - bar - chat;
  const bool focus = sheet_focus_;
  sheet_focus_ = false;
  ImGui::PushStyleColor(ImGuiCol_WindowBg, IM_COL32(18, 21, 30, 255));  // 뒤의 장이 비치지 않게
  if (focus) ImGui::SetNextWindowFocus();
  draw_info_panel(pos, ImVec2(size.x, info));
  if (chat > 0) {
    if (focus) ImGui::SetNextWindowFocus();
    draw_chat_bar(ImVec2(pos.x, pos.y + info), ImVec2(size.x, chat));
  }
  ImGui::SetNextWindowPos(ImVec2(pos.x, pos.y + info + chat));
  ImGui::SetNextWindowSize(ImVec2(size.x, bar));
  if (focus) ImGui::SetNextWindowFocus();
  ImGui::Begin("##sheet_bar", nullptr,
               ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings);
  const ImVec2 o = ImGui::GetCursorScreenPos();
  if (ImGui::Button(wxstr(1388), ImVec2(size.x * 0.4f, 0))) sheet_open_ = false;
  draw_exit_button(ImVec2(pos.x + size.x - ImGui::GetStyle().WindowPadding.x, o.y));
  ImGui::End();
  ImGui::PopStyleColor();
}

void App::draw_battle_portrait(ImVec2 size) {
  const ImVec2 lo(0, safe_top_), hi(size.x, size.y - safe_bottom_);
  const bool cam = camera_;
  const float U = cam ? (hi.x - lo.x) / kTotalW : std::min((hi.x - lo.x) / kTotalW, (hi.y - lo.y) / kTotalH);
  const float g = kGap * U, x0 = (size.x - kTotalW * U) / 2 + g, x1 = size.x - x0;
  field_bg_ = draw_skin_bg("bg", ImVec2(0, 0), size, 195);
  ImGui::SetNextWindowPos(ImVec2(0, 0));
  ImGui::SetNextWindowSize(size);
  ImGui::PushStyleColor(ImGuiCol_WindowBg, field_bg_ ? IM_COL32(0, 0, 0, 0) : IM_COL32(16, 19, 28, 255));
  ImGui::Begin("##battle", nullptr,
               ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoScrollWithMouse |
                   ImGuiWindowFlags_NoBringToFrontOnFocus | ImGuiWindowFlags_NoSavedSettings);
  ImGui::PopStyleColor();
  const int opp = 1 - viewer_;
  auto life = [&](int p) {
    return static_cast<int>(game_.zone_cards(viewer_, game_.zone(static_cast<uint8_t>(p), "life_cloth")).size());
  };
  float y = lo.y + g;
  auto next = [&](float h) {
    const float at = y;
    y += h * U + g;
    return at;
  };
  // 자리를 먼저 다 정한다
  const float y_opp = next(kOppBar);
  float rows_opp[4], rows_me[4], y_mid = 0, y_me, y_card, y_req, y_hand;
  if (!cam) {
    for (int i = 3; i >= 0; --i) rows_opp[i] = next(i >= 2 ? kRow : kSlotW);
    y_mid = next(kMid);
    for (int i = 0; i < 4; ++i) rows_me[i] = next(i >= 2 ? kRow : kSlotW);
    y_me = next(kMyBar), y_card = next(kCard), y_req = next(kReq), y_hand = y;
    field_center_ = ImVec2(size.x / 2, y_mid + kMid * U / 2);
    field_min_ = lo;
    field_max_ = hi;
  } else {  // 아래 고정 줄을 밑에서부터, 그 사이가 카메라 창
    y_hand = hi.y - g - kHand * U;
    y_req = y_hand - g - kReq * U;
    y_card = y_req - g - kCard * U;
    y_me = y_card - g - kMyBar * U;
    field_min_ = ImVec2(lo.x, y);
    field_max_ = ImVec2(hi.x, y_me - g);
    field_center_ = ImVec2((field_min_.x + field_max_.x) / 2, (field_min_.y + field_max_.y) / 2);
  }
  sd_lo_ = sd_hi_ = ImVec2(0, 0);  // SD 캐릭터를 세울 자리가 없다

  const float bar_split = x0 + (x1 - x0) * 0.66f;
  player_panel(opp, ImVec2(x0, y_opp), ImVec2(bar_split - g, y_opp + kOppBar * U), life(opp));
  portrait_hand(opp, ImVec2(bar_split, y_opp), ImVec2(x1, y_opp + kOppBar * U));
  if (cam) {
    portrait_camera(field_min_, field_max_, U);
  } else {
    portrait_side(opp, ImVec2(x0 - g, 0), rows_opp, U);
    draw_middle_bar(ImVec2(x0, y_mid), ImVec2(x1, y_mid + kMid * U));
    portrait_side(viewer_, ImVec2(x0 - g, 0), rows_me, U);
  }
  player_panel(viewer_, ImVec2(x0, y_me), ImVec2(x1, y_me + kMyBar * U), life(viewer_));
  // 선택 창이 카드 줄을 덮으면 그 창 바로 위로 옮긴다(고르면서 효과를 읽게)
  const bool covered = prompt_top_frame_ >= ImGui::GetFrameCount() - 1 && prompt_top_ < y_card + kCard * U;
  if (!covered) portrait_card_strip(ImVec2(x0, y_card), ImVec2(x1, y_card + kCard * U));
  cell(ImVec2(x0, y_req), ImVec2(x1, y_req + kReq * U));
  draw_bar_request(ImVec2(x0 + g, y_req), ImVec2(x1 - g, y_req + kReq * U));
  portrait_hand(viewer_, ImVec2(x0, y_hand), ImVec2(x1, hi.y - g));
  ImGui::End();

  draw_zone_window();
  draw_host_window();
  draw_action_menu();
  draw_ability_picker();
  draw_prompt();
  // 선택 창에 이미 나와 있는 카드(요청한 카드)면 다시 보일 필요가 없다
  const auto& req = game_.request();
  const bool shown = req && req->source && game_.card(viewer_, req->source).cid == preview_cid_;
  if (covered && preview_cid_ && !shown && !sheet_open_) {
    const float h = 240 * U;
    ImGui::SetNextWindowPos(ImVec2(x0, std::max(lo.y, prompt_top_ - h - g)));
    ImGui::SetNextWindowSize(ImVec2(x1 - x0, h));
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(0, 0));
    ImGui::PushStyleColor(ImGuiCol_WindowBg, IM_COL32(24, 28, 40, 255));
    ImGui::Begin("##strip_up", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoFocusOnAppearing);
    ImGui::PopStyleColor();
    ImGui::PopStyleVar();
    portrait_card_strip(ImGui::GetWindowPos(), ImVec2(ImGui::GetWindowPos().x + x1 - x0, ImGui::GetWindowPos().y + h));
    ImGui::End();
  }
  draw_skip_confirm();
  if (game_.replaying()) draw_replay_controls(ImVec2(size.x / 2, y_req));
  draw_sheet(lo, ImVec2(size.x, hi.y - lo.y));
  draw_moves();
  draw_fx();

  // 카드를 길게 누르면 전문. 창이 위에 떠서, 손을 떼도 그 카드가 눌리지 않는다
  const ImGuiIO& io = ImGui::GetIO();
  const float slop = ImGui::GetFontSize();
  if (!sheet_open_ && hover_frame_ == ImGui::GetFrameCount() && io.MouseDownDuration[0] > 0.45f &&
      io.MouseDragMaxDistanceSqr[0] < slop * slop)
    open_sheet();
}

// 카메라 창: 상대 장 / 턴·페이즈 줄 / 내 장을 kZoom배로 그린 스크롤 창. 스크롤 위치가 카메라다.
// 요청이 바뀌면 고를 카드가 있는 존들의 가운데(없으면 턴·페이즈 줄)로 부드럽게 옮긴다. 끌면 멈추고, ◎ 버튼으로 다시 따라간다
void App::portrait_camera(ImVec2 a, ImVec2 b, float U) {
  const float Z = U * kZoom, g = kGap * Z, cw = kTotalW * Z;
  const float ch = (4 * kSlotW + 4 * kRow + kMid) * Z + 10 * g;
  const ImVec2 view(b.x - a.x, b.y - a.y);
  ImGui::SetCursorScreenPos(a);
  ImGui::SetNextWindowContentSize(ImVec2(cw, ch));
  ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(0, 0));
  ImGui::BeginChild("##cam", view, 0, ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoBackground);
  ImGui::PopStyleVar();
  ImGuiWindow* win = ImGui::GetCurrentWindow();
  const ImVec2 o = ImGui::GetCursorScreenPos();  // 스크롤이 반영된 내용의 왼쪽 위
  float y = o.y + g;
  auto next = [&](float h) {
    const float at = y;
    y += h * Z + g;
    return at;
  };
  float rows_opp[4], rows_me[4];
  for (int i = 3; i >= 0; --i) rows_opp[i] = next(i >= 2 ? kRow : kSlotW);
  const float y_mid = next(kMid);
  for (int i = 0; i < 4; ++i) rows_me[i] = next(i >= 2 ? kRow : kSlotW);

  // 이 창 안에서 적은 존 자리만 따로 모은다(패는 창 밖이라 카메라가 따라가지 않는다)
  std::map<int, Spot> outside;
  outside.swap(zone_spot_);
  portrait_side(1 - viewer_, ImVec2(o.x, 0), rows_opp, Z);
  // 턴·페이즈 줄은 버튼이 있어 좌우로는 화면 폭에 고정(위아래로만 장과 같이 움직인다)
  draw_middle_bar(ImVec2(a.x + g, y_mid), ImVec2(b.x - g, y_mid + kMid * Z));
  portrait_side(viewer_, ImVec2(o.x, 0), rows_me, Z);
  const std::map<int, Spot> inside = zone_spot_;
  for (const auto& [z, s] : outside) zone_spot_.emplace(z, s);

  const auto& r = game_.request();
  std::string key;
  if (r) {
    key = std::to_string(r->type) + "/" + std::to_string(r->player) + "/" + std::to_string(r->hint) + "/" + std::to_string(r->source) + "/" +
          std::to_string(r->options.size());
    if (!r->options.empty()) key += "/" + std::to_string(r->options[0].handle);
  }
  if (key != cam_key_) {
    cam_key_ = key;
    cam_retarget_ = true;
  }
  if (cam_retarget_) {
    cam_retarget_ = false;
    cam_follow_ = true;
    ImVec2 lo(FLT_MAX, FLT_MAX), hi(-FLT_MAX, -FLT_MAX);
    if (r && mine(*r) && r->type == WX_REQ_SELECT_CARDS)
      for (const ReqOption& opt : r->options)
        if (auto s = inside.find(game_.card(viewer_, opt.handle).zone); s != inside.end()) {
          lo = ImVec2(std::min(lo.x, s->second.c.x), std::min(lo.y, s->second.c.y));
          hi = ImVec2(std::max(hi.x, s->second.c.x), std::max(hi.y, s->second.c.y));
        }
    const ImVec2 c = lo.x <= hi.x ? center(lo, hi) : ImVec2(o.x + cw / 2, y_mid + kMid * Z / 2);
    cam_target_ = ImVec2(c.x - o.x - view.x / 2, c.y - o.y - view.y / 2);
  }
  if (dragging_ && drag_window_ == win->ID) cam_follow_ = false;
  if (cam_follow_) {
    const float k = std::min(1.0f, ImGui::GetIO().DeltaTime * 10);
    const ImVec2 t(std::clamp(cam_target_.x, 0.0f, win->ScrollMax.x), std::clamp(cam_target_.y, 0.0f, win->ScrollMax.y));
    const ImVec2 now(win->Scroll.x, win->Scroll.y);
    ImGui::SetScrollX(now.x + (t.x - now.x) * k);
    ImGui::SetScrollY(now.y + (t.y - now.y) * k);
    if (std::abs(t.x - now.x) < 1 && std::abs(t.y - now.y) < 1 && win->ScrollMax.y > 0) cam_follow_ = false;
  }
  // 제자리 버튼(창 오른쪽 위, 스크롤과 상관없이)
  const float bs = ImGui::GetFrameHeight() * 1.3f;
  ImGui::SetCursorScreenPos(ImVec2(b.x - bs - g, a.y + g));
  if (ImGui::Button("◎##cam_home", ImVec2(bs, bs))) cam_retarget_ = true;
  ImGui::EndChild();
}

void App::portrait_hand(int p, ImVec2 a, ImVec2 b) {
  const int z = game_.zone(static_cast<uint8_t>(p), "hand");
  const float w = std::min((b.y - a.y) / kRatio, (b.x - a.x) * 0.3f);
  const ImVec2 c = center(a, b);
  note_zone(z, c, w, false);
  card_row(game_.zone_cards(viewer_, z), c, b.x - a.x, w, CardOpt{});
}

// 손가락으로 끌어서 스크롤(ImGui는 휠·스크롤 막대뿐이다). 누른 곳의 스크롤되는 창이 끄는 방향으로 따라오고,
// 끌기 시작하면 눌렀던 항목은 놓는다(목록을 밀었는데 눌리지 않게).
// 손을 떼면 밀던 힘으로 미끄러지다 멈추고, 미끄러지는 중에 누르면 서기만 한다(그 자리의 항목은 안 눌린다)
void App::touch_scroll() {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const ImGuiIO& io = ImGui::GetIO();
  auto scrolls = [](const ImGuiWindow* w) { return w->ScrollMax.x > 0 || w->ScrollMax.y > 0; };
  // 옮긴 만큼 스크롤한다. 끝에 닿았으면 false
  auto move = [&](ImGuiWindow* w, float d) {
    const float at = drag_x_ ? w->Scroll.x : w->Scroll.y, max = drag_x_ ? w->ScrollMax.x : w->ScrollMax.y, to = std::clamp(at - d, 0.0f, max);
    if (drag_x_) ImGui::SetScrollX(w, to);
    else ImGui::SetScrollY(w, to);
    return to > 0 && to < max;
  };
  const float dt = std::max(io.DeltaTime, 1e-4f);
  if (fling_caught_) {  // 세운 손가락이 누른 항목을 놓는다
    ImGui::ClearActiveID();
    fling_caught_ = ImGui::IsMouseDown(0);
  }
  if (fling_) {
    ImGuiWindow* w = ImGui::FindWindowByID(drag_window_);
    if (ImGui::IsMouseClicked(0)) {
      fling_ = false;
      fling_caught_ = true;
    } else if (!w || !w->WasActive || !move(w, fling_v_ * dt) || std::abs(fling_v_) < 40) {
      fling_ = false;
    } else {
      fling_v_ *= std::exp(-2.2f * dt);
      return;
    }
  }
  if (ImGui::IsMouseClicked(0)) {
    ImGuiWindow* w = g.HoveredWindow;
    while (w && !scrolls(w) && (w->Flags & ImGuiWindowFlags_ChildWindow)) w = w->ParentWindow;
    const bool on_bar = w && (io.MousePos.x >= w->InnerRect.Max.x || io.MousePos.y >= w->InnerRect.Max.y);
    drag_window_ = w && scrolls(w) && !on_bar ? w->ID : 0;
    dragging_ = false;
  }
  if (ImGui::IsMouseReleased(0) && dragging_) {
    dragging_ = false;
    fling_ = std::abs(fling_v_) > 200;
    return;
  }
  ImGuiWindow* w = ImGui::IsMouseDown(0) && drag_window_ ? ImGui::FindWindowByID(drag_window_) : nullptr;
  if (!w) return;
  if (!dragging_) {
    const ImVec2 d = ImGui::GetMouseDragDelta(0, 0);
    if (std::max(std::abs(d.x), std::abs(d.y)) < ImGui::GetFontSize() * 0.6f) return;
    drag_x_ = std::abs(d.x) > std::abs(d.y);
    if ((drag_x_ ? w->ScrollMax.x : w->ScrollMax.y) <= 0) {  // 그 방향으로는 안 움직이는 창(슬라이더를 끄는 중일 수도 있다)
      drag_window_ = 0;
      return;
    }
    dragging_ = true;
    fling_v_ = 0;
    ImGui::ClearActiveID();
  }
  const float d = drag_x_ ? io.MouseDelta.x : io.MouseDelta.y;
  // 떼기 직전의 빠르기. 멈췄다 떼면 0에 가까워져 안 미끄러진다
  fling_v_ = std::clamp(fling_v_ + (d / dt - fling_v_) * 0.35f, -12000.0f, 12000.0f);
  move(w, d);
}

}  // namespace wxframe
