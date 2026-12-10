#pragma once
// 신경망 정책 추론(ai-design 3-7). 학습은 nn/(PyTorch), 여기서는 내보낸 가중치(.wxn)로 순전파만 한다.
// 구조는 nn/wxnn/model.py와 같아야 한다(바꾸면 둘 다): 토큰 임베딩 → pre-LN 트랜스포머 L층 → 후보·그만 토큰마다 점수, 평균 풀링 → 가치
#include <cstdint>
#include <string>
#include <unordered_map>
#include <vector>

#include "wx_ai.h"

namespace wxai_impl {

class Net {
 public:
  // .wxn 내용. 실패하면 false(error)
  bool load(const uint8_t* data, size_t len, std::string& error);
  bool empty() const { return d_ == 0; }
  // 후보·그만 토큰(순서대로)의 점수와 가치(−1..1)
  void forward(const std::vector<wxai_token>& tokens, std::vector<float>& logits, float& value) const;

 private:
  struct Linear {
    std::vector<float> w, b;  // w: [out][in]
    int in = 0, out = 0;
    void apply(const float* x, float* y) const;
  };
  struct Norm {
    std::vector<float> w, b;
    void apply(const float* x, float* y, int d) const;
  };
  struct Layer {
    Norm ln1, ln2;
    Linear qkv, proj, ff1, ff2;
  };
  int F_ = 0, d_ = 0, heads_ = 0, ff_ = 0;
  std::unordered_map<uint32_t, int> cid_, desc_, aux_;  // 값 → 임베딩 줄(0 = 모름)
  std::vector<float> emb_type_, emb_cid_, emb_desc_, emb_aux_;
  Linear in_;
  std::vector<Layer> layers_;
  Norm ln_f_;
  Linear pol1_, pol2_, val1_, val2_;
};

}  // namespace wxai_impl
