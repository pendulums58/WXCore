#pragma once
// AI 학습 앱 화면(설계 docs/ai-tools.md 1절). 덱 고르기 → 학습 종류·설정 → 시작. 학습은 러너 프로세스가 한다
#include <deque>
#include <string>
#include <vector>

#include "job.h"
#include "child_process.h"

namespace wxtrainer {

class App {
 public:
  explicit App(const std::string& root);
  void draw();
  void draw_hidden() { poll(); }  // 창을 내렸을 때도 다음 묶음을 띄운다
  // 창을 닫으려 할 때. 학습 중이면 확인 창을 띄우고 false
  bool can_quit();
  bool quit_requested() const { return quit_; }
  // 확인용 실행(--kind·--units·--games·--start): 종류와 설정을 정하고 바로 새로 시작
  void dev_set(const std::string& kind, int units, int games);
  void dev_start() { start_new(); }
  bool busy() const { return active_; }

 private:
  struct Deck {
    std::string stem, name, format;
    bool built = false;  // 러너의 구축덱 풀(이름에 「시험」이 없다)
    bool on = false;
  };
  struct Settings {
    int units = 10, games = 400, pairs = 4, validate = 2000, holdout = 400, horizon = 2;
    float adopt_z = 1.64f, lambda = 0.7f, alpha = 0.05f;
    int picks = 0;  // 갈라 보기: 0 행동 선택, 1 카드 고르기(--picks), 2 판마다 번갈아(--both)
    bool vs_end = false, fresh = false;
    bool vtree = false;  // 갈라 보기·V 진단: 트리 V(value_tree.json)를 쓴다
    int every = 4;       // V 상태 기록: 판·자리마다 상태 몇 개 중 하나
    int seed = 1;
    int threads = 1;  // 생성자에서 CPU 수 − 1
    int trees = 400, depth = 5, min_leaf = 100;  // 행동 이득 모델
    float lr = 0.05f;
    int eval_every = 5, eval_games = 1000;  // 신경망 PPO: 몇 세대마다 몇 판 평가
  };
  struct Point {
    double x, y;
  };
  struct Gen {
    int gen;
    double validate, built, lower;
    bool adopted;
  };

  void load_decks();
  void load_staged(const std::string& kind);  // staging의 작업이 있으면 설정·덱을 화면에
  void load_history(const std::string& kind);
  void select_where(bool (*pred)(const Deck&, const std::string&), const std::string& arg);

  void draw_decks();
  void draw_settings();
  void draw_run();
  void draw_results();
  void draw_popups();
  void chart(const char* id, const char* title, const std::vector<std::vector<Point>>& series, const std::vector<unsigned>& colors,
             double ref, bool percent, float height);

  void start_new();
  void resume_job();
  bool launch();
  void poll();
  void handle(const std::string& line);
  void stop();
  void log(const std::string& line);
  std::string runner_exe() const;
  void draw_ppo_results();  // 신경망 PPO: 평가한 세대를 골라 채택
  const char* kind_id() const;

  wxjob::Paths paths_;
  std::vector<Deck> decks_;
  char search_[128] = "";
  char prefix_[64] = "AI_";
  int kind_ = 0;  // wxjob::kinds() 순서(0 train … 8 ppo)
  Settings set_[9];

  // 실행
  Process proc_;
  wxjob::Job job_;
  bool active_ = false;      // 작업이 진행 중(묶음 사이 포함)
  bool stopping_ = false;
  bool saw_end_ = false;
  int done_at_launch_ = 0;   // 이번 러너를 띄울 때 끝낸 세대
  double session_frac0_ = 0;  // 이번 세션을 시작할 때 전체 진행 비율
  double run_frac_ = 0;       // 이번 러너의 진행 비율
  double active_sec_ = 0;     // 일시정지를 뺀 경과 시간
  double last_tick_ = 0;
  std::string stage_;
  double live_rate_ = -1;
  std::vector<Point> live_;   // 지금 단계의 승률(판 → 승률)
  std::vector<std::pair<double, double>> pairs_;
  std::vector<Gen> gens_;
  std::vector<Gen> ppo_gens_;  // 신경망 PPO: validate = 손 규칙 AI 상대, built = 채택본 상대
  std::vector<Point> metric_[10];  // … 9 = 신경망 PPO의 KL(증류 정책과의 거리)  // value: 로그 손실·정확도, branch: 칸 수, tags: 고르기 키 수, model: 검증 오차(나무 수), vcheck: 순서 일치율(V·life_diff)
  std::deque<std::string> log_;
  std::string status_;
  std::string error_;

  // 결과·백업
  std::vector<std::string> backups_;
  int backup_sel_ = 0;
  int ppo_pick_ = -1;  // 채택할 PPO 세대(-1 = 평가 마지막)
  std::string popup_;  // 열 확인 창
  bool quit_ = false;
};

}  // namespace wxtrainer
