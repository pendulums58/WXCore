#include "child_process.h"

#define NOMINMAX
#include <windows.h>

namespace wxtrainer {

namespace {

// NtSuspendProcess·NtResumeProcess(ntdll): 프로세스의 모든 스레드를 한 번에 멈춘다
using NtProcFn = LONG(NTAPI*)(HANDLE);
NtProcFn nt_fn(const char* name) {
  static HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
  return ntdll ? reinterpret_cast<NtProcFn>(reinterpret_cast<void*>(GetProcAddress(ntdll, name))) : nullptr;
}

}  // namespace

std::wstring widen(const std::string& s) {
  if (s.empty()) return {};
  const int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), nullptr, 0);
  std::wstring w(static_cast<size_t>(n), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), w.data(), n);
  return w;
}

std::string narrow(const std::wstring& w) {
  if (w.empty()) return {};
  const int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()), nullptr, 0, nullptr, nullptr);
  std::string s(static_cast<size_t>(n), '\0');
  WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()), s.data(), n, nullptr, nullptr);
  return s;
}

std::wstring quote_arg(const std::wstring& a) {
  if (!a.empty() && a.find_first_of(L" \t\"") == std::wstring::npos) return a;
  std::wstring o = L"\"";
  size_t slashes = 0;
  for (const wchar_t c : a) {
    if (c == L'\\') {
      ++slashes;
      continue;
    }
    if (c == L'"') o.append(slashes * 2 + 1, L'\\');
    else o.append(slashes, L'\\');
    slashes = 0;
    o += c;
  }
  o.append(slashes * 2, L'\\');
  return o + L"\"";
}

Process::~Process() {
  kill();
  close();
}

bool Process::start(const std::string& exe, const std::vector<std::string>& args, const std::string& cwd, std::string& err) {
  close();
  SECURITY_ATTRIBUTES sa{sizeof sa, nullptr, TRUE};
  HANDLE rd = nullptr, wr = nullptr;
  if (!CreatePipe(&rd, &wr, &sa, 0)) {
    err = "파이프를 만들지 못함";
    return false;
  }
  SetHandleInformation(rd, HANDLE_FLAG_INHERIT, 0);
  std::wstring cmd = quote_arg(widen(exe));
  for (const auto& a : args) cmd += L" " + quote_arg(widen(a));
  STARTUPINFOW si{};
  si.cb = sizeof si;
  si.dwFlags = STARTF_USESTDHANDLES;
  si.hStdOutput = wr;
  si.hStdError = wr;
  si.hStdInput = GetStdHandle(STD_INPUT_HANDLE);
  PROCESS_INFORMATION pi{};
  const std::wstring wcwd = widen(cwd);
  const BOOL ok = CreateProcessW(nullptr, cmd.data(), nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr,
                                 wcwd.empty() ? nullptr : wcwd.c_str(), &si, &pi);
  CloseHandle(wr);  // 자식만 쓰는 끝을 닫아야 자식이 끝날 때 읽기가 끝난다
  if (!ok) {
    CloseHandle(rd);
    err = "러너를 띄우지 못함(오류 " + std::to_string(GetLastError()) + "): " + exe;
    return false;
  }
  CloseHandle(pi.hThread);
  proc_ = pi.hProcess;
  out_read_ = rd;
  pid_ = pi.dwProcessId;
  exit_code_ = -1;
  suspended_ = false;
  partial_.clear();
  reader_ = std::thread([this, rd] {
    char buf[4096];
    DWORD n = 0;
    while (ReadFile(rd, buf, sizeof buf, &n, nullptr) && n > 0) {
      std::lock_guard<std::mutex> g(mu_);
      partial_.append(buf, n);
      size_t nl;
      while ((nl = partial_.find('\n')) != std::string::npos) {
        std::string line = partial_.substr(0, nl);
        if (!line.empty() && line.back() == '\r') line.pop_back();
        lines_.push_back(std::move(line));
        partial_.erase(0, nl + 1);
      }
    }
    std::lock_guard<std::mutex> g(mu_);
    if (!partial_.empty()) lines_.push_back(std::move(partial_)), partial_.clear();
  });
  return true;
}

bool Process::running() {
  if (!proc_) return false;
  if (WaitForSingleObject(proc_, 0) != WAIT_OBJECT_0) return true;
  DWORD code = 0;
  GetExitCodeProcess(proc_, &code);
  exit_code_ = static_cast<int>(code);
  if (reader_.joinable()) reader_.join();  // 남은 출력을 다 읽는다
  CloseHandle(proc_);
  proc_ = nullptr;
  if (out_read_) CloseHandle(out_read_), out_read_ = nullptr;
  suspended_ = false;
  return false;
}

std::vector<std::string> Process::take_lines() {
  std::lock_guard<std::mutex> g(mu_);
  std::vector<std::string> out;
  out.swap(lines_);
  return out;
}

bool Process::suspend() {
  const auto fn = nt_fn("NtSuspendProcess");
  if (!proc_ || suspended_ || !fn || fn(proc_) < 0) return false;
  suspended_ = true;
  return true;
}

bool Process::resume() {
  const auto fn = nt_fn("NtResumeProcess");
  if (!proc_ || !suspended_ || !fn || fn(proc_) < 0) return false;
  suspended_ = false;
  return true;
}

void Process::kill() {
  if (!proc_) return;
  if (suspended_) resume();
  TerminateProcess(proc_, 1);
  WaitForSingleObject(proc_, 5000);
  running();
}

void Process::close() {
  if (reader_.joinable()) reader_.join();
  if (proc_) CloseHandle(proc_), proc_ = nullptr;
  if (out_read_) CloseHandle(out_read_), out_read_ = nullptr;
}

}  // namespace wxtrainer
