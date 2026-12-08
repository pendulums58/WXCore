// 행동 이득 모델(ai-design 3-6): 회귀 트리 앙상블(GBDT). 입력은 판 특징(Brain::features) + 선택지 특징(Brain::option_features),
// 출력은 그 후보의 갈라 보기 이득(V 단위, 같은 지점 후보 평균 대비). 학습은 wx_runner --fit-model(runner/gbdt.cpp)
//
// 파일(ai/data/action_model.json):
//   {"format": "wx-gbdt-1", "names": ["판 특징…", "선택지 특징…"], "nx": 판 특징 수, "base": 상수,
//    "trees": [[특징, 문턱, 왼쪽, 오른쪽, 값, …], …], …(보고용 값)}
//   노드는 5개 수씩. 특징 < 0이면 잎(값). 아니면 x[특징] <= 문턱이면 왼쪽 노드 번호, 아니면 오른쪽
#pragma once

#include <cstdint>
#include <cstdlib>
#include <string>
#include <vector>

namespace wxai_impl {

class TreeModel {
 public:
  struct Node {
    int32_t f = -1;
    float t = 0;
    int32_t l = 0, r = 0;
    float v = 0;
  };

  bool empty() const { return trees_.empty(); }
  size_t dim() const { return names_.size(); }
  size_t board_dim() const { return nx_; }
  const std::vector<std::string>& names() const { return names_; }

  // 파일 내용을 읽는다. 형식이 틀리면 false(모델 없음)
  bool load(const std::string& json) {
    trees_.clear();
    names_.clear();
    if (json.find("\"wx-gbdt-1\"") == std::string::npos) return false;
    // 이름
    size_t p = json.find("\"names\"");
    if (p == std::string::npos || (p = json.find('[', p)) == std::string::npos) return false;
    const size_t names_end = json.find(']', p);
    for (size_t q = json.find('"', p); q != std::string::npos && q < names_end; q = json.find('"', q)) {
      const size_t e = json.find('"', q + 1);
      if (e == std::string::npos) return false;
      names_.push_back(json.substr(q + 1, e - q - 1));
      q = e + 1;
    }
    nx_ = static_cast<size_t>(number_after(json, "\"nx\""));
    base_ = static_cast<float>(number_after(json, "\"base\""));
    // 나무들: "trees": [[…], […]]
    p = json.find("\"trees\"");
    if (p == std::string::npos || (p = json.find('[', p)) == std::string::npos) return false;
    const char* s = json.c_str() + p + 1;
    while (*s) {
      while (*s == ' ' || *s == '\n' || *s == '\r' || *s == ',') ++s;
      if (*s == ']') break;
      if (*s != '[') return fail();
      ++s;
      std::vector<Node> t;
      while (true) {
        while (*s == ' ' || *s == '\n' || *s == '\r' || *s == ',') ++s;
        if (*s == ']') {
          ++s;
          break;
        }
        double v[5];
        for (double& x : v) {
          while (*s == ' ' || *s == ',' || *s == '\n') ++s;
          char* e = nullptr;
          x = std::strtod(s, &e);
          if (e == s) return fail();
          s = e;
        }
        Node n;
        n.f = static_cast<int32_t>(v[0]);
        n.t = static_cast<float>(v[1]);
        n.l = static_cast<int32_t>(v[2]);
        n.r = static_cast<int32_t>(v[3]);
        n.v = static_cast<float>(v[4]);
        t.push_back(n);
      }
      for (const Node& n : t)
        if (n.f >= 0 && (n.f >= static_cast<int32_t>(names_.size()) || n.l <= 0 || n.r <= 0 ||
                         n.l >= static_cast<int32_t>(t.size()) || n.r >= static_cast<int32_t>(t.size())))
          return fail();
      if (t.empty()) return fail();
      trees_.push_back(std::move(t));
    }
    return !trees_.empty();
  }

  // x는 dim()개
  double predict(const float* x) const {
    double y = base_;
    for (const auto& t : trees_) {
      int32_t i = 0;
      while (t[static_cast<size_t>(i)].f >= 0) {
        const Node& n = t[static_cast<size_t>(i)];
        i = x[n.f] <= n.t ? n.l : n.r;
      }
      y += t[static_cast<size_t>(i)].v;
    }
    return y;
  }

 private:
  bool fail() {
    trees_.clear();
    return false;
  }
  static double number_after(const std::string& json, const char* key) {
    size_t p = json.find(key);
    if (p == std::string::npos || (p = json.find(':', p)) == std::string::npos) return 0;
    return std::strtod(json.c_str() + p + 1, nullptr);
  }

  std::vector<std::vector<Node>> trees_;
  std::vector<std::string> names_;
  size_t nx_ = 0;
  float base_ = 0;
};

}  // namespace wxai_impl
