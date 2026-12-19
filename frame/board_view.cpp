// 덱 게시판 창(설계: 데이터 폴더 「덱 게시판」). 덱 편집기의 「덱 게시판」 버튼으로 연다.
//   목록: 포맷·검색·정렬, 20개씩 → 글 보기: 설명과 덱 레시피, 받기·추천·고치기·지우기 → 쓰기: 지금 편집 중인 덱(저장한 것)을 올린다
#include <imgui.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <ctime>
#include <fstream>

#include "deck_editor.h"
#include "json.h"
#include "view.h"

#include "strings.h"
namespace wxframe {

namespace {

std::string date_of(long long t) {
  const std::time_t tt = static_cast<std::time_t>(t);
  std::tm tm{};
#ifdef _WIN32
  localtime_s(&tm, &tt);
#else
  localtime_r(&tt, &tm);
#endif
  char buf[32];
  std::strftime(buf, sizeof buf, "%Y-%m-%d", &tm);
  return buf;
}

// 글 제목 → 덱 파일 이름(파일 이름에 못 쓰는 글자는 _로)
std::string stem_of(std::string s) {
  for (char& c : s)
    if (std::strchr("\\/:*?\"<>|", c)) c = '_';
  return s.empty() ? "deck" : s;
}

}  // namespace

// 글의 덱을 카드 그림으로(보기만). 손을 올리면 크게
void App::board_grid(const char* head, const std::vector<wx::Cid>& cards, bool lrig) {
  ImGui::TextDisabled("%s", head);
  ImGui::PushID(lrig ? "lrig" : "main");  // 두 격자의 카드 번호가 겹치지 않게
  const float pad = 4.0f;
  const int per_row = portrait() ? 5 : 10;
  const float w = std::floor((ImGui::GetContentRegionAvail().x - pad * (per_row - 1)) / per_row), h = w * kRatio;
  const ImVec2 o = ImGui::GetCursorScreenPos();
  ImDrawList* dl = ImGui::GetWindowDrawList();
  for (size_t i = 0; i < cards.size(); ++i) {
    const ImVec2 a(o.x + (i % per_row) * (w + pad), o.y + (i / per_row) * (h + pad)), b(a.x + w, a.y + h);
    const Texture& t = tex_.card(cards[i], board_.deck.print_of(lrig, i));
    const wxtest::CardEntry* e = db_.entry(cards[i]);
    if (t.id) card_image(dl, t, a, b);
    else {
      dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, 255));
      if (e) dl->AddText(ImGui::GetFont(), ImGui::GetFontSize() * 0.7f, ImVec2(a.x + 3, a.y + 3), IM_COL32_WHITE, e->name.c_str(), nullptr, w - 6);
    }
    ImGui::SetCursorScreenPos(a);
    ImGui::PushID(static_cast<int>(i));
    ImGui::InvisibleButton("c", ImVec2(w, h));
    if (ImGui::IsItemHovered()) {
      dl->AddRect(a, b, IM_COL32(255, 255, 255, 160), 0, 0, 2.0f);
      ImGui::BeginTooltip();
      const float tw = px(240);
      const ImVec2 p = ImGui::GetCursorScreenPos();
      ImGui::Dummy(ImVec2(tw, tw * kRatio));
      if (t.id) card_image(ImGui::GetWindowDrawList(), t, p, ImVec2(p.x + tw, p.y + tw * kRatio));
      if (e) ImGui::TextUnformatted(e->name.c_str());
      ImGui::EndTooltip();
    }
    ImGui::PopID();
  }
  const int rows = (static_cast<int>(cards.size()) + per_row - 1) / per_row;
  ImGui::SetCursorScreenPos(ImVec2(o.x, o.y + rows * (h + pad)));
  ImGui::Dummy(ImVec2(0, pad));
  ImGui::PopID();
}

void App::board_list(int page) {
  board_.page = page;
  std::string q = "?page=" + std::to_string(page) + (board_.sort ? "&sort=likes" : "");
  if (board_.format > 0) q += std::string("&format=") + kFormats[board_.format - 1];
  if (board_.query[0]) q += "&q=" + url_escape(board_.query);
  if (!board_client_.send("list", "GET", q)) board_.message = board_client_.error();
}

void App::board_open() {
  board_.open = true;
  board_.mode = Board::List;
  board_.message.clear();
  board_list(0);
}

void App::board_handle(const BoardClient::Result& r) {
  if (!r.err.empty()) {
    board_.message = r.err;
    return;
  }
  board_.message.clear();
  if (r.tag == "list") {
    if (!parse_board_list(r.body, board_.posts, board_.more)) board_.message = wxstr(1692);
  } else if (r.tag == "post") {
    BoardPost p;
    if (!parse_board_post(r.body, p)) {
      board_.message = wxstr(1692);
      return;
    }
    wxtest::DeckFile d;
    std::string err;
    board_.deck_error.clear();
    if (wxtest::load_deck_text(p.deck, db_, d, err, p.title)) ed_order(d);
    else board_.deck_error = err, d = {};
    board_.deck = std::move(d);
    board_.post = std::move(p);
    board_.mode = Board::Post;
    board_.deleting = false;
    board_.password[0] = 0;
  } else if (r.tag == "like") {
    wxtest::Json j;
    if (wxtest::parse_json(r.body, j))
      if (const wxtest::Json* n = j.get("likes"); n && n->num()) board_.post.likes = *n->num();
  } else if (r.tag == "create" || r.tag == "update") {
    wxtest::Json j;
    const wxtest::Json* id = wxtest::parse_json(r.body, j) ? j.get("id") : nullptr;
    board_.password[0] = 0;
    if (id && id->num()) board_client_.send("post", "GET", "/" + std::to_string(*id->num()));
  } else if (r.tag == "delete") {
    board_.mode = Board::List;
    board_list(board_.page);
  }
}

void App::board_dialog() {
  if (!board_.open) return;
  BoardClient::Result result;
  if (board_client_.take(result)) board_handle(result);
  if (!ImGui::IsPopupOpen("##board")) ImGui::OpenPopup("##board");
  const ImGuiViewport* vp = ImGui::GetMainViewport();
  ImGui::SetNextWindowPos(vp->GetCenter(), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::SetNextWindowSize(ImVec2(std::min(vp->Size.x * 0.96f, px(920)), vp->Size.y * 0.9f), ImGuiCond_Always);
  ImVec4 bg = ImGui::GetStyleColorVec4(ImGuiCol_PopupBg);
  bg.w = 1;  // 테마의 팝업 바탕은 반투명이라 뒤의 덱이 비친다
  ImGui::PushStyleColor(ImGuiCol_PopupBg, bg);
  const bool shown = ImGui::BeginPopupModal("##board", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings);
  ImGui::PopStyleColor();
  if (!shown) return;
  const bool busy = board_client_.busy();
  const std::string cur = ed_.file >= 0 && ed_.file < static_cast<int>(decks_.size()) ? decks_[ed_.file] : "";

  // 쓰기 창을 연다: 0 = 새 글(지금 덱), 그 밖은 열어 본 글 고치기
  auto write = [&](long long id) {
    board_.mode = Board::Write;
    board_.edit_id = static_cast<int>(id);
    board_.replace_deck = false;
    board_.password[0] = 0;
    const bool edit = id != 0;
    std::snprintf(board_.title, sizeof board_.title, "%s", edit ? board_.post.title.c_str() : ed_.name);
    std::snprintf(board_.author, sizeof board_.author, "%s", edit ? board_.post.author.c_str() : nick_);
    board_.write_format = format_index(edit ? board_.post.format : ed_.deck.format);
    std::snprintf(board_.body.data(), board_.body.size(), "%s", edit ? board_.post.body.c_str() : "");
  };

  ImGui::TextUnformatted(wxstr(1733));
  ImGui::SameLine();
  if (busy) ImGui::TextDisabled(wxstr(1702));
  else if (!board_.message.empty()) ImGui::TextColored(ImVec4(1, 0.55f, 0.4f, 1), "%s", board_.message.c_str());
  flow(wxstr(1388));
  if (ImGui::Button(wxstr(1388))) {
    board_.open = false;
    ImGui::CloseCurrentPopup();
  }
  ImGui::Separator();
  ImGui::BeginDisabled(busy);

  if (board_.mode == Board::List) {
    const char* formats[] = {wxstr(1732), kFormatLabels[0], kFormatLabels[1], kFormatLabels[2]};
    ImGui::SetNextItemWidth(px(140));
    if (combo("##bformat", &board_.format, formats, 4)) board_list(0);
    ImGui::SameLine();
    const char* sorts[] = {wxstr(1731), wxstr(1730)};
    ImGui::SetNextItemWidth(px(110));
    if (combo("##bsort", &board_.sort, sorts, 2)) board_list(0);
    if (!portrait()) ImGui::SameLine();
    ImGui::SetNextItemWidth(px(220));
    const bool enter = ImGui::InputTextWithHint("##bq", wxstr(1729), board_.query, sizeof board_.query,
                                                ImGuiInputTextFlags_EnterReturnsTrue);
    flow(wxstr(1098));
    if (ImGui::Button(wxstr(1098)) || enter) board_list(0);
    flow(wxstr(1717));
    if (ImGui::Button(wxstr(1717))) write(0);
    ImGui::Separator();
    ImGui::BeginChild("##bposts", ImVec2(0, -ImGui::GetFrameHeightWithSpacing() - px(6)));
    if (board_.posts.empty()) ImGui::TextDisabled(wxstr(1728));
    for (const BoardPost& p : board_.posts) {
      ImGui::PushID(static_cast<int>(p.id));
      const std::string label = std::string("[") + kFormatLabels[format_index(p.format)] + "] " + p.title;
      if (row(label.c_str())) board_client_.send("post", "GET", "/" + std::to_string(p.id));
      ImGui::Indent();
      ImGui::TextDisabled(wxstr(1727), p.author.c_str(), p.likes, date_of(p.created).c_str());
      ImGui::Unindent();
      ImGui::PopID();
    }
    ImGui::EndChild();
    ImGui::BeginDisabled(board_.page == 0);
    if (ImGui::Button(wxstr(1726))) board_list(board_.page - 1);
    ImGui::EndDisabled();
    ImGui::SameLine();
    ImGui::Text(wxstr(1725), board_.page + 1);
    ImGui::SameLine();
    ImGui::BeginDisabled(!board_.more);
    if (ImGui::Button(wxstr(1724))) board_list(board_.page + 1);
    ImGui::EndDisabled();
  } else if (board_.mode == Board::Post) {
    const BoardPost& p = board_.post;
    if (ImGui::Button(wxstr(1170))) board_.mode = Board::List;
    ImGui::TextWrapped("%s", p.title.c_str());
    ImGui::TextDisabled(wxstr(1723), p.author.c_str(), kFormatLabels[format_index(p.format)], p.likes,
                        date_of(p.created).c_str());
    const std::string stem = stem_of(p.title);
    const bool local = std::find(decks_.begin(), decks_.end(), stem) != decks_.end();
    if (ImGui::Button(local ? wxstr(1700) : wxstr(1722))) {
      std::ofstream f(wxtest::data_dir() + "/decks/" + stem + ".json", std::ios::binary | std::ios::trunc);
      f << p.deck;
      if (f.close(); !f) {
        board_.message = wxstr(1095) + stem;
      } else {
        reload_deck_list();
        // 저장 안 한 변경이 없으면 받은 덱을 바로 편집기에 연다
        if (!ed_.dirty) ed_load(static_cast<int>(std::find(decks_.begin(), decks_.end(), stem) - decks_.begin()));
        board_.message = wxstr(1699) + stem + ".json";
      }
    }
    if (local && ImGui::IsItemHovered()) ImGui::SetTooltip(wxstr(1721), stem.c_str());
    flow(wxstr(1720));
    if (ImGui::Button(wxstr(1720)))
      board_client_.send("like", "POST", "/" + std::to_string(p.id) + "/like", "{\"voter\": " + json_quote(board_voter_id()) + "}");
    flow(wxstr(1707));
    if (ImGui::Button(wxstr(1707))) write(p.id);
    flow(wxstr(1080));
    if (ImGui::Button(wxstr(1080))) board_.deleting = true;
    if (board_.deleting) {
      ImGui::SetNextItemWidth(px(200));
      ImGui::InputTextWithHint("##bdelpw", wxstr(1711), board_.password, sizeof board_.password, ImGuiInputTextFlags_Password);
      flow(wxstr(1698));
      if (ImGui::Button(wxstr(1698)))
        board_client_.send("delete", "DELETE", "/" + std::to_string(p.id), "{\"password\": " + json_quote(board_.password) + "}");
      flow(wxstr(1719));
      if (ImGui::Button(wxstr(1719))) board_.deleting = false;
    }
    ImGui::Separator();
    ImGui::BeginChild("##bpost");
    if (!p.body.empty()) {
      ImGui::TextWrapped("%s", p.body.c_str());
      ImGui::Separator();
    }
    if (!board_.deck_error.empty()) ImGui::TextColored(ImVec4(1, 0.55f, 0.4f, 1), "%s", board_.deck_error.c_str());
    char head[128];
    std::snprintf(head, sizeof head, wxstr(1071), board_.deck.lrig.size());
    board_grid(head, board_.deck.lrig, true);
    int lb = 0;
    for (wx::Cid c : board_.deck.main)
      if (const wxtest::CardEntry* e = db_.entry(c); e && e->life_burst) ++lb;
    std::snprintf(head, sizeof head, wxstr(1069), board_.deck.main.size(), lb);
    board_grid(head, board_.deck.main, false);
    ImGui::EndChild();
  } else {
    const bool edit = board_.edit_id != 0;
    ImGui::TextUnformatted(edit ? wxstr(1718) : wxstr(1717));
    ImGui::SetNextItemWidth(px(420));
    ImGui::InputTextWithHint("##btitle", wxstr(1716), board_.title, sizeof board_.title);
    ImGui::SetNextItemWidth(px(200));
    ImGui::InputTextWithHint("##bauthor", wxstr(1577), board_.author, sizeof board_.author);
    ImGui::SameLine();
    ImGui::SetNextItemWidth(px(140));
    combo("##bwformat", &board_.write_format, kFormatLabels, 3);
    if (edit) ImGui::Checkbox(wxstr(1715), &board_.replace_deck);
    const bool need_deck = !edit || board_.replace_deck;
    const bool deck_ok = !need_deck || (!cur.empty() && !ed_.dirty);
    if (need_deck) {
      if (deck_ok) ImGui::TextDisabled(wxstr(1714), cur.c_str());
      else ImGui::TextColored(ImVec4(1, 0.8f, 0.3f, 1), wxstr(1713));
    }
    ImGui::InputTextMultiline("##bbody", board_.body.data(), board_.body.size(), ImVec2(-1, px(portrait() ? 180 : 240)));
    if (!board_.body[0] && !ImGui::IsItemActive()) {  // 여러 줄 칸에는 hint가 없어 빈 칸 위에 그린다
      const ImVec2 at = ImGui::GetItemRectMin();
      ImGui::GetWindowDrawList()->AddText(ImVec2(at.x + 6, at.y + 4), ImGui::GetColorU32(ImGuiCol_TextDisabled), wxstr(1712));
    }
    ImGui::SetNextItemWidth(px(200));
    ImGui::InputTextWithHint("##bpw", edit ? wxstr(1711) : wxstr(1710), board_.password, sizeof board_.password,
                             ImGuiInputTextFlags_Password);
    ImGui::SameLine();
    ImGui::TextDisabled(edit ? wxstr(1709) : wxstr(1708));
    ImGui::BeginDisabled(!deck_ok || !board_.title[0] || !board_.author[0] || !board_.password[0]);
    if (ImGui::Button(edit ? wxstr(1707) : wxstr(1706))) {
      std::string deck = board_.post.deck;
      if (need_deck && !wxtest::read_deck_text(wxtest::data_dir() + "/decks/" + cur + ".json", deck)) {
        board_.message = wxstr(1097) + cur;
      } else {
        const std::string json = "{\"title\": " + json_quote(board_.title) + ", \"author\": " + json_quote(board_.author) +
                                 ", \"format\": " + json_quote(kFormats[board_.write_format]) +
                                 ", \"body\": " + json_quote(board_.body.data()) + ", \"deck\": " + json_quote(deck) +
                                 ", \"password\": " + json_quote(board_.password) + "}";
        if (edit) board_client_.send("update", "PUT", "/" + std::to_string(board_.edit_id), json);
        else board_client_.send("create", "POST", "", json);
      }
    }
    ImGui::EndDisabled();
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077))) board_.mode = edit ? Board::Post : Board::List;
  }
  ImGui::EndDisabled();
  ImGui::EndPopup();
}

}  // namespace wxframe
