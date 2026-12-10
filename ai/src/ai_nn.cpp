#include "ai_nn.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <map>

namespace wxai_impl {

namespace {

// .wxn: "WXNN", u32 버전(1), u32 텐서 수, 텐서마다 { u16 이름 길이, 이름, u8 형(0 f32, 1 i32), u8 차원 수, u32 크기…, 값 }
struct Tensor {
  int dtype = 0;
  std::vector<uint32_t> dims;
  std::vector<float> f;
  std::vector<int32_t> i;
  size_t size() const {
    size_t n = 1;
    for (uint32_t d : dims) n *= d;
    return n;
  }
};

constexpr int kTokenTypes = 6;  // WXAI_TOKEN_GAME .. WXAI_TOKEN_DECK

}  // namespace

void Net::Linear::apply(const float* x, float* y) const {
  for (int o = 0; o < out; ++o) {
    const float* row = w.data() + static_cast<size_t>(o) * in;
    float s = b[o];
    for (int k = 0; k < in; ++k) s += row[k] * x[k];
    y[o] = s;
  }
}

void Net::Norm::apply(const float* x, float* y, int d) const {
  float mean = 0, var = 0;
  for (int k = 0; k < d; ++k) mean += x[k];
  mean /= d;
  for (int k = 0; k < d; ++k) var += (x[k] - mean) * (x[k] - mean);
  var /= d;
  const float inv = 1.0f / std::sqrt(var + 1e-5f);
  for (int k = 0; k < d; ++k) y[k] = (x[k] - mean) * inv * w[k] + b[k];
}

bool Net::load(const uint8_t* data, size_t len, std::string& error) {
  *this = Net();
  size_t pos = 0;
  bool bad = false;
  auto take = [&](void* out, size_t n) {
    if (pos + n > len) {
      bad = true;
      return;
    }
    std::memcpy(out, data + pos, n);
    pos += n;
  };
  auto u32 = [&] {
    uint32_t v = 0;
    take(&v, 4);
    return v;
  };
  char magic[4]{};
  take(magic, 4);
  if (bad || std::memcmp(magic, "WXNN", 4) != 0) {
    error = "신경망 파일이 아님(WXNN)";
    return false;
  }
  if (u32() != 1) {
    error = "신경망 파일 버전이 다름";
    return false;
  }
  std::map<std::string, Tensor> ts;
  const uint32_t n = u32();
  for (uint32_t t = 0; t < n && !bad; ++t) {
    uint16_t nl = 0;
    take(&nl, 2);
    std::string name(nl, '\0');
    take(name.data(), nl);
    uint8_t dtype = 0, nd = 0;
    take(&dtype, 1);
    take(&nd, 1);
    Tensor x;
    x.dtype = dtype;
    for (int k = 0; k < nd; ++k) x.dims.push_back(u32());
    if (bad || x.size() > (len - std::min(pos, len)) / 4) {
      bad = true;
      break;
    }
    if (dtype == 0) {
      x.f.resize(x.size());
      take(x.f.data(), x.f.size() * 4);
    } else {
      x.i.resize(x.size());
      take(x.i.data(), x.i.size() * 4);
    }
    ts[name] = std::move(x);
  }
  if (bad || pos != len) {
    error = "신경망 파일이 잘림";
    return false;
  }
  std::string missing;
  auto get = [&](const std::string& name, int dtype, std::vector<uint32_t> dims) -> Tensor* {
    auto it = ts.find(name);
    if (it == ts.end() || it->second.dtype != dtype || (!dims.empty() && it->second.dims != dims)) {
      if (missing.empty()) missing = name;
      return nullptr;
    }
    return &it->second;
  };
  const Tensor* cfg = get("config", 1, {});
  if (!cfg || cfg->size() < 5) {
    error = "신경망 파일에 config가 없음";
    return false;
  }
  const int F = cfg->i[0], d = cfg->i[1], L = cfg->i[2], H = cfg->i[3], ff = cfg->i[4], hh = cfg->size() > 5 ? cfg->i[5] : d;
  if (F != WXAI_TOKEN_F || d <= 0 || H <= 0 || d % H || L < 0 || ff <= 0 || hh <= 0) {
    error = "신경망 config가 안 맞음(토큰 특징 수 " + std::to_string(F) + ", 지금 " + std::to_string(WXAI_TOKEN_F) + ")";
    return false;
  }
  const uint32_t D = static_cast<uint32_t>(d);
  auto vocab = [&](const char* vname, const char* ename, std::unordered_map<uint32_t, int>& map, std::vector<float>& emb) {
    const Tensor* v = get(vname, 1, {});
    if (!v) return;
    const Tensor* e = get(ename, 0, {static_cast<uint32_t>(v->size() + 1), D});
    if (!e) return;
    for (size_t k = 0; k < v->size(); ++k) map[static_cast<uint32_t>(v->i[k])] = static_cast<int>(k + 1);
    emb = e->f;
  };
  auto linear = [&](const std::string& name, int in, int out, Linear& l) {
    const Tensor* w = get(name + ".w", 0, {static_cast<uint32_t>(out), static_cast<uint32_t>(in)});
    const Tensor* b = get(name + ".b", 0, {static_cast<uint32_t>(out)});
    if (!w || !b) return;
    l.w = w->f;
    l.b = b->f;
    l.in = in;
    l.out = out;
  };
  auto norm = [&](const std::string& name, Norm& nm) {
    const Tensor* w = get(name + ".w", 0, {D});
    const Tensor* b = get(name + ".b", 0, {D});
    if (!w || !b) return;
    nm.w = w->f;
    nm.b = b->f;
  };
  vocab("vocab_cid", "emb_cid", cid_, emb_cid_);
  vocab("vocab_desc", "emb_desc", desc_, emb_desc_);
  vocab("vocab_aux", "emb_aux", aux_, emb_aux_);
  if (const Tensor* e = get("emb_type", 0, {kTokenTypes, D})) emb_type_ = e->f;
  linear("in", F, d, in_);
  layers_.resize(L);
  for (int l = 0; l < L; ++l) {
    const std::string p = "l" + std::to_string(l) + ".";
    norm(p + "ln1", layers_[l].ln1);
    norm(p + "ln2", layers_[l].ln2);
    linear(p + "qkv", d, 3 * d, layers_[l].qkv);
    linear(p + "proj", d, d, layers_[l].proj);
    linear(p + "ff1", d, ff, layers_[l].ff1);
    linear(p + "ff2", ff, d, layers_[l].ff2);
  }
  norm("ln_f", ln_f_);
  linear("pol1", d, hh, pol1_);
  linear("pol2", hh, 1, pol2_);
  linear("val1", d, hh, val1_);
  linear("val2", hh, 1, val2_);
  if (!missing.empty()) {
    *this = Net();
    error = "신경망 파일에 텐서가 없거나 모양이 다름: " + missing;
    return false;
  }
  F_ = F;
  d_ = d;
  heads_ = H;
  ff_ = ff;
  return true;
}

void Net::forward(const std::vector<wxai_token>& tokens, std::vector<float>& logits, float& value) const {
  logits.clear();
  value = 0;
  const int T = static_cast<int>(tokens.size()), d = d_;
  if (!d || !T) return;
  std::vector<float> h(static_cast<size_t>(T) * d), a(h.size()), qkv(static_cast<size_t>(T) * 3 * d), att(h.size()),
      tmp(d), ffm(ff_), score(T);
  auto add_emb = [&](float* x, const std::unordered_map<uint32_t, int>& map, const std::vector<float>& emb, uint32_t key) {
    if (emb.empty()) return;
    const auto it = map.find(key);
    const float* e = emb.data() + static_cast<size_t>(it == map.end() ? 0 : it->second) * d;
    for (int k = 0; k < d; ++k) x[k] += e[k];
  };
  for (int t = 0; t < T; ++t) {
    float* x = h.data() + static_cast<size_t>(t) * d;
    in_.apply(tokens[t].f, x);
    const float* te = emb_type_.data() + static_cast<size_t>(std::min<int>(tokens[t].type, kTokenTypes - 1)) * d;
    for (int k = 0; k < d; ++k) x[k] += te[k];
    add_emb(x, cid_, emb_cid_, tokens[t].cid);
    add_emb(x, desc_, emb_desc_, tokens[t].desc);
    add_emb(x, aux_, emb_aux_, tokens[t].aux);
  }
  const int H = heads_, dh = d / H;
  const float scale = 1.0f / std::sqrt(static_cast<float>(dh));
  for (const Layer& L : layers_) {
    for (int t = 0; t < T; ++t) {
      L.ln1.apply(h.data() + static_cast<size_t>(t) * d, a.data() + static_cast<size_t>(t) * d, d);
      L.qkv.apply(a.data() + static_cast<size_t>(t) * d, qkv.data() + static_cast<size_t>(t) * 3 * d);
    }
    for (int hd = 0; hd < H; ++hd) {
      for (int t = 0; t < T; ++t) {
        const float* q = qkv.data() + static_cast<size_t>(t) * 3 * d + hd * dh;
        float mx = -1e30f;
        for (int s = 0; s < T; ++s) {
          const float* k = qkv.data() + static_cast<size_t>(s) * 3 * d + d + hd * dh;
          float v = 0;
          for (int j = 0; j < dh; ++j) v += q[j] * k[j];
          score[s] = v * scale;
          mx = std::max(mx, score[s]);
        }
        float sum = 0;
        for (int s = 0; s < T; ++s) sum += score[s] = std::exp(score[s] - mx);
        float* o = att.data() + static_cast<size_t>(t) * d + hd * dh;
        std::fill(o, o + dh, 0.0f);
        for (int s = 0; s < T; ++s) {
          const float* v = qkv.data() + static_cast<size_t>(s) * 3 * d + 2 * d + hd * dh;
          const float w = score[s] / sum;
          for (int j = 0; j < dh; ++j) o[j] += w * v[j];
        }
      }
    }
    for (int t = 0; t < T; ++t) {
      float* x = h.data() + static_cast<size_t>(t) * d;
      L.proj.apply(att.data() + static_cast<size_t>(t) * d, tmp.data());
      for (int k = 0; k < d; ++k) x[k] += tmp[k];
      L.ln2.apply(x, a.data(), d);
      L.ff1.apply(a.data(), ffm.data());
      for (float& m : ffm) m = std::max(m, 0.0f);
      L.ff2.apply(ffm.data(), tmp.data());
      for (int k = 0; k < d; ++k) x[k] += tmp[k];
    }
  }
  std::vector<float> pooled(d, 0.0f), mid(pol1_.out);
  for (int t = 0; t < T; ++t) {
    float* x = h.data() + static_cast<size_t>(t) * d;
    ln_f_.apply(x, a.data(), d);
    for (int k = 0; k < d; ++k) pooled[k] += a[k] / T;
    if (tokens[t].type != WXAI_TOKEN_OPTION && tokens[t].type != WXAI_TOKEN_STOP) continue;
    pol1_.apply(a.data(), mid.data());
    for (float& m : mid) m = std::max(m, 0.0f);
    float y = 0;
    pol2_.apply(mid.data(), &y);
    logits.push_back(y);
  }
  std::vector<float> vm(val1_.out);
  val1_.apply(pooled.data(), vm.data());
  for (float& m : vm) m = std::max(m, 0.0f);
  float v = 0;
  val2_.apply(vm.data(), &v);
  value = std::tanh(v);
}

}  // namespace wxai_impl
