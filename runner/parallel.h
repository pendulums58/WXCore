#pragma once
// 학습 대전을 여러 스레드로(--threads N). 판마다 코어·AI 인스턴스가 따로라 대전끼리 나눌 것은 카드 DB뿐이고,
// 그것은 스레드마다 따로 연다(wxfuzz::real_db). 결과는 부르는 쪽이 판 번호 순서대로 합친다: 스레드 수와 상관없이 같은 결과
#include <functional>

namespace wxpar {

// 스레드 수(1이면 지금 스레드만). 일꾼 스레드는 한 번 만들어 끝까지 쓴다(스레드마다 연 카드 DB·캐시를 다시 쓰게)
void set_threads(int n);
int threads();
// fn(i)를 i = 0..n-1마다 부른다. 순서는 정하지 않고, 모두 끝나면 돌아온다. 지금 스레드도 같이 일한다
void run(int n, const std::function<void(int)>& fn);

}  // namespace wxpar
