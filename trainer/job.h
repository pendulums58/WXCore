#pragma once
// AI 학습 앱(wx_trainer)과 러너가 같이 쓰는 부품(설계 docs/ai-tools.md 1절). 화면(SDL·ImGui)에 의존하지 않는다.
// - 진행 한 줄 JSON: 러너가 --progress-json이면 표준 출력에 {"wx":"종류", …}를 한 줄씩 낸다. 앱이 읽는다
// - 작업(job.json): 학습 종류·설정·끝낸 세대. 멈췄다 세대 단위로 이어 한다
// - 결과는 ai/data/staging/<종류>/에 쓰고, 「채택」해야 ai/data/로 옮긴다(옮기기 전에 ai/data/backup/<시각>/에 백업)
// - 잠금: 같은 데이터 파일을 쓰는 학습은 한 번에 하나(ai/data/staging/<종류>.lock에 러너 pid)
#include <cstdint>
#include <filesystem>
#include <map>
#include <string>
#include <vector>

namespace wxjob {

namespace fs = std::filesystem;

// ── 한 줄 JSON(평평한 객체: 문자열·숫자만) ──

class Out {
 public:
  explicit Out(const char* type);
  Out& str(const char* key, const std::string& v);
  Out& num(const char* key, double v);
  std::string line() const { return s_ + "}"; }

 private:
  std::string s_;
};

// --progress-json이면 표준 출력에 한 줄(바로 flush)
void set_enabled(bool on);
bool enabled();
void emit(const Out& o);

struct Line {
  std::string type;  // "wx" 값
  std::map<std::string, std::string> s;
  std::map<std::string, double> n;
  double num(const std::string& k, double def = 0) const;
  std::string str(const std::string& k, const std::string& def = "") const;
};

// {"wx": …}로 시작하는 평평한 객체만 받는다(그 밖의 줄은 보통 로그라 false). job.json은 wx가 없어도 읽는다(need_type=false)
bool parse_line(const std::string& text, Line& out, bool need_type = true);

// ── 학습 종류 ──

struct Kind {
  const char* id;         // job.json·폴더 이름
  const char* label;      // 화면
  const char* data_file;  // ai/data/의 결과 파일(비면 채택할 결과가 없는 종류)
  const char* report;     // staging/<id>/의 보고서(train은 reports/ 폴더의 마지막 gen-N.md)
};
const std::vector<Kind>& kinds();  // train, value, branch, tags, model, vcheck, vstates(data_file 없음: 채택 없음), vtree, ppo(신경망, python)
const Kind* find_kind(const std::string& id);

// ── 경로 ──

struct Paths {
  fs::path root;  // 데이터 폴더(레포 최상단)
  fs::path data() const { return root / "ai" / "data"; }
  fs::path staging(const std::string& kind) const { return data() / "staging" / kind; }
  fs::path lock(const std::string& kind) const { return data() / "staging" / (kind + ".lock"); }
  fs::path backups() const { return data() / "backup"; }
  fs::path reports() const { return root / "ai" / "reports"; }
};

// ── 작업 ──

struct Job {
  std::string kind = "train";
  int units = 10;       // 세대 수(train) 또는 묶음 수(value·branch: 한 번 실행 = 한 묶음 = 한 세대)
  int done_units = 0;   // value·branch: 끝낸 묶음. train은 결과 파일의 generation − start_gen으로 센다
  int start_gen = 0;    // train: 시작할 때 결과 파일의 generation
  uint64_t seed = 1;
  // 종류별 옵션(이름 → 값). 이름은 러너 옵션과 같다(pairs·games·validate·adopt_z·holdout·lambda·alpha·horizon·picks·vs_end·threads)
  std::map<std::string, double> opt;
  std::vector<std::string> decks;  // staging/<종류>/decks.txt(러너 --deck-list)
};

bool save_job(const Paths& p, const Job& j, std::string& err);
bool load_job(const Paths& p, const std::string& kind, Job& j, std::string& err);  // decks.txt도
// train 결과 파일의 generation(없으면 0)
int file_generation(const fs::path& weights);
// 끝낸 세대. train은 파일에서 센다
int units_done(const Paths& p, const Job& j);
// 새 작업: staging/<종류>/를 비우고 job.json·decks.txt를 쓴다. fresh가 아니면 ai/data/의 결과 파일을 복사해 이어서 배운다
bool start_job(const Paths& p, Job& j, bool fresh, std::string& err);
// 다음 실행할 러너 인자(실행 파일 이름 뺌). 남은 세대가 없으면 빈 목록. ppo는 python 인자(첫째가 nn/ppo.py)
std::vector<std::string> runner_args(const Paths& p, const Job& j);
// 러너가 아닌 프로그램으로 도는 종류의 실행 파일(ppo: nn/.venv/Scripts/python.exe, 없으면 PATH의 python). 러너면 빈 문자열
std::string program(const Paths& p, const Job& j);
// 한 번 실행이 정상으로 끝났을 때(value·branch는 묶음 하나를 끝낸 것으로 센다)
bool finish_run(const Paths& p, Job& j, std::string& err);
// 보고서 파일(없으면 빈 경로)
fs::path report_path(const Paths& p, const Job& j);

// ── 잠금 ──

bool process_alive(uint32_t pid);
// 다른 살아 있는 pid가 잡고 있으면 false(holder에 그 pid). 죽은 pid의 잠금은 넘겨받는다
bool lock(const Paths& p, const std::string& kind, uint32_t pid, uint32_t* holder = nullptr);
void unlock(const Paths& p, const std::string& kind);
bool locked(const Paths& p, const std::string& kind, uint32_t* holder = nullptr);

// ── 채택·백업·되돌리기 ──

// staging의 결과(와 보고서)를 ai/data/(ai/reports/)로. 옮기기 전에 ai/data/의 그 파일을 backup/<stamp>/에 둔다.
// 성공하면 staging/<종류>/를 지운다. stamp가 비면 지금 시각
bool adopt(const Paths& p, const std::string& kind, std::string& err, std::string stamp = "");
// ppo: 평가해서 남긴 세대(staging/ppo/gen_NNN.wxn과 .pt가 다 있는 것, 작은 것부터)
std::vector<int> ppo_gens(const Paths& p);
// ppo: 고른 세대를 ai/data/policy.wxn(프레임 AI)·policy.pt(이어 배우기)로. 백업은 adopt와 같다. staging은 남긴다(계속 배울 수 있게)
bool adopt_ppo(const Paths& p, int gen, std::string& err, std::string stamp = "");
// 백업 폴더 이름(새것부터)
std::vector<std::string> backups(const Paths& p);
// backup/<stamp>/의 파일을 ai/data/로 되돌린다. 되돌리기 전의 파일도 backup/<지금>-before-restore/에 남긴다
bool restore(const Paths& p, const std::string& stamp, std::string& err);
std::string now_stamp();

}  // namespace wxjob
