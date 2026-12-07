#include "parallel.h"

#include <algorithm>
#include <atomic>
#include <condition_variable>
#include <mutex>
#include <thread>
#include <vector>

namespace wxpar {

namespace {

struct Pool {
  std::vector<std::thread> workers;
  std::mutex mu;
  std::condition_variable wake, done;
  const std::function<void(int)>* fn = nullptr;
  int n = 0;
  std::atomic<int> next{0};
  int busy = 0;            // 이번 일을 아직 하고 있는 일꾼
  unsigned long long job = 0;  // 일마다 하나씩 오른다(일꾼이 새 일인지 안다)
  bool quit = false;

  // 남은 i를 가져가며 돈다
  void drain() {
    for (int i; (i = next.fetch_add(1)) < n;) (*fn)(i);
  }

  void worker() {
    unsigned long long seen = 0;
    for (;;) {
      {
        std::unique_lock<std::mutex> l(mu);
        wake.wait(l, [&] { return quit || job != seen; });
        if (quit) return;
        seen = job;
      }
      drain();
      std::lock_guard<std::mutex> l(mu);
      if (--busy == 0) done.notify_all();
    }
  }

  ~Pool() { resize(0); }

  void resize(int count) {
    {
      std::lock_guard<std::mutex> l(mu);
      quit = true;
    }
    wake.notify_all();
    for (auto& t : workers) t.join();
    workers.clear();
    quit = false;
    for (int i = 0; i < count; ++i) workers.emplace_back([this] { worker(); });
  }
};

Pool& pool() {
  static Pool p;
  return p;
}

int g_threads = 1;

}  // namespace

void set_threads(int n) {
  n = std::clamp(n, 1, 256);
  if (n == g_threads) return;
  g_threads = n;
  pool().resize(n - 1);
}

int threads() { return g_threads; }

void run(int n, const std::function<void(int)>& fn) {
  if (n <= 0) return;
  Pool& p = pool();
  if (p.workers.empty() || n == 1) {
    for (int i = 0; i < n; ++i) fn(i);
    return;
  }
  {
    std::lock_guard<std::mutex> l(p.mu);
    p.fn = &fn;
    p.n = n;
    p.next = 0;
    p.busy = static_cast<int>(p.workers.size());
    ++p.job;
  }
  p.wake.notify_all();
  p.drain();
  std::unique_lock<std::mutex> l(p.mu);
  p.done.wait(l, [&] { return p.busy == 0; });
}

}  // namespace wxpar
