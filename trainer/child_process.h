#pragma once
// 러너 프로세스 하나(Windows). 표준 출력·오류를 한 파이프로 받아 줄 단위로 모은다(읽기는 따로 스레드).
// 러너가 죽어도 앱은 그대로다: 종료 코드만 남는다.
// 띄운 프로세스는 Job Object에 넣는다: 그 자식(신경망 PPO의 python이 띄운 러너)까지 같이 멈추고·끄고, 앱이 꺼져도 같이 꺼진다
#include <cstdint>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace wxtrainer {

class Process {
 public:
  Process() = default;
  ~Process();
  Process(const Process&) = delete;
  Process& operator=(const Process&) = delete;

  // exe와 인자(UTF-8), 작업 폴더. 실패하면 false와 err
  bool start(const std::string& exe, const std::vector<std::string>& args, const std::string& cwd, std::string& err);
  bool running();
  int exit_code() const { return exit_code_; }
  uint32_t pid() const { return pid_; }
  // 지금까지 받은 줄을 가져간다
  std::vector<std::string> take_lines();
  // 일시정지·이어서(자식까지 프로세스 전체를 멈춘다), 중지(자식까지 강제 종료)
  bool suspend();
  bool resume();
  void kill();
  bool suspended() const { return suspended_; }

 private:
  void close();

  void* proc_ = nullptr;  // HANDLE
  void* job_ = nullptr;   // Job Object(HANDLE): 띄운 프로세스와 그 자식들
  void* out_read_ = nullptr;
  uint32_t pid_ = 0;
  int exit_code_ = -1;
  bool suspended_ = false;
  std::thread reader_;
  std::mutex mu_;
  std::vector<std::string> lines_;
  std::string partial_;
};

// Windows 명령줄 인용(CommandLineToArgvW 규칙)
std::wstring quote_arg(const std::wstring& a);
std::wstring widen(const std::string& s);
std::string narrow(const std::wstring& s);

}  // namespace wxtrainer
