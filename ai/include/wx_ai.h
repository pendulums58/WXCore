/* 대전 AI 공개 API(설계: docs/ai-design.md). 껍데기(러너·프레임·aibot)는 이것만 쓴다.
 *
 * 루프
 *   wxai_create → 반복 { 그 플레이어 뷰의 메시지를 wxai_on_messages로 넘김;
 *                        요청이 왔으면 wxai_respond → wx_set_response(또는 wx_cancel) }
 *
 * AI는 넘겨받은 뷰 메시지만 본다(코어 조회 API를 부르지 않는다). 효과가 반영된 파워 등은 껍데기가
 * 그 뷰로 만든 UPDATE 메시지(FieldModel::make_update, 온라인 게스트가 받는 것과 같다)로 넘긴다.
 * 응답이 거부되면(wx_set_response가 WX_ERR_INVALID, 또는 MSG_RETRY) 새 요청 메시지 없이 wxai_respond를 다시 부른다.
 * AI는 그걸 거부로 보고 다른 후보를 낸다.
 */
#ifndef WX_AI_H
#define WX_AI_H

#include <stddef.h>
#include <stdint.h>

#include "wx_api.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct wxai wxai;

/* 카드 속성(카드 DB의 card_props 표, 빌드 때 계산). AI는 카드 텍스트를 읽지 않고 이것만 본다 */
typedef struct wxai_card_props {
  uint32_t flags;          /* 비트 0 「あなたのトラッシュ」를 쓴다, 1 상대 시그니에 건다, 2 【起】《ダウン》, 3~7 거는 제약 종류, 8 팀 아이콘 */
  uint16_t down_cost;      /* 능력 줄(설명 번호 slot 16+i)마다 비트 i: 코스트가 《ダウン》 */
  uint16_t key_leave;      /* 비트 i: 「このキーを場から」가 코스트 */
  int8_t mode_score[32];   /* 설명 번호 slot의 문장을 모드로 고를 때 점수(0 = 상대 시그니에 안 걸림) */
  const char* arts;        /* 아츠 프로필 부호(빈 문자열이면 없음). 다음 호출 전까지 유효하면 된다 */
} wxai_card_props;

typedef struct wxai_options {
  uint64_t seed;   /* AI 전용 PRNG 시드. 같은 시드 + 같은 메시지면 같은 응답 */
  uint8_t player;  /* AI가 맡은 플레이어(0 또는 1). 이 뷰의 메시지를 넘긴다 */
  uint32_t flags;  /* WXAI_FLAG_* */
  /* 카드 데이터(종류·색·레벨·코스트 등 인쇄 값). 코어와 같은 콜백. 없으면 판단 없이 무작위 */
  wx_card_reader card_reader;
  void* card_user;
  /* 카드 속성(card_props). NULL을 돌려주거나 콜백이 없으면 속성 없음(오리카 등) */
  const wxai_card_props* (*props_reader)(void* user, uint32_t cid);
  /* 내 덱(메인 + 루리그 덱 cid). 색 수요·위협 관련도를 계산한다 */
  const uint32_t* deck;
  size_t n_deck;
  /* 가중치 파일(ai/data/weights.json) 내용. NULL이면 기본값 */
  const char* weights_json;
  /* 덱 전용 로직(ai/executors/<덱 파일 이름>.lua) 내용과 이름(오류 메시지용). NULL이면 없음 */
  const char* executor_lua;
  const char* executor_name;
  /* 카드 점수표(ai/data/card_values.json) 내용. NULL이면 쓰지 않는다(가중치 card_value가 크기) */
  const char* card_values_json;
  /* 행동 태그(ai/data/action_tags.json, wx_runner --learn-tags) 내용. 카드 고르기가 하는 일(배니시·패로 등)을 안다.
     있으면 그 고르기의 칸 종류가 128 + 태그(내 카드)·192 + 태그(상대 카드). 그 칸이 없으면 힌트 칸으로 본다. NULL이면 쓰지 않는다 */
  const char* action_tags_json;
  /* 행동 이득 모델(ai/data/action_model.json, wx_runner --fit-model) 내용. 가중치 action_model이 크기. NULL이면 쓰지 않는다 */
  const char* action_model_json;
  /* 신경망 정책(ai/data/policy.wxn, ai-design 3-7) 내용과 길이. 있으면 판단(점수 함수·executor) 대신 이것으로 고른다.
     파일이 안 맞으면 쓰지 않고 wxai_error에 남긴다 */
  const uint8_t* policy;
  size_t n_policy;
  /* 신경망 정책의 온도: 0이면 가장 높은 후보, 아니면 softmax(점수/온도)로 뽑는다(강화학습 셀프 플레이) */
  float policy_temp;
} wxai_options;

/* 신경망 정책의 입력 토큰(ai-design 3-7). 순서: [판, 요청, 카드…, 남은 덱…, 후보(선택지 순)…, 그만]
   cid·desc·aux는 임베딩 키(학습 덱에 없던 값은 「모름」), f는 수치 특징. 장의 시그니는 f[70] = 정면이 비었다 */
#define WXAI_TOKEN_F 72
#define WXAI_TOKEN_GAME 0
#define WXAI_TOKEN_REQUEST 1  /* cid 출처 카드, desc 출처 효과, aux 힌트 */
#define WXAI_TOKEN_CARD 2     /* 이 뷰가 아는 카드 하나. cid */
#define WXAI_TOKEN_OPTION 3   /* 선택지 하나. cid 학습 칸 카드, desc 능력 문장, aux 요청 종류 << 8 | 행동 종류(또는 값). f[69] = 반복 막기로 가림 */
#define WXAI_TOKEN_STOP 4     /* 여러 장 고르기의 「그만」 */
#define WXAI_TOKEN_DECK 5     /* 내 덱 리스트 − 내가 본 내 카드(덱·라이프 밖) = 덱이나 라이프에 남은 카드 한 종류. cid, f[71] = 장수 / 4 */
typedef struct wxai_token {
  uint8_t type;
  uint32_t cid, desc, aux;
  float f[WXAI_TOKEN_F];
} wxai_token;

/* 판단 없이 후보 모양에 맞춘 무작위로 답한다(러너의 랜덤 상대, 학습 리그의 랜덤 상대) */
#define WXAI_FLAG_RANDOM 0x1
#define WXAI_FLAG_NO_GUARD 0x2  /* 헛수 가드(헛쓰는 아츠·레벨이 안 맞는 그로우 보조·빈 칸 고르기)를 끈다. 비교(--guard-ab)용 */

/* wxai_respond 결과 */
#define WXAI_ANSWER 0      /* picks를 wx_set_response로 */
#define WXAI_CANCEL 1      /* wx_cancel(모든 후보가 거부된 cancelable 요청) */
#define WXAI_NO_REQUEST 2  /* 응답할 요청이 없다 */
#define WXAI_GIVE_UP 3     /* 더 낼 후보가 없다(코어 쪽 문제) */

wxai* wxai_create(const wxai_options* opt);
void wxai_destroy(wxai* ai);

/* 메시지 하나(u32 size부터) */
void wxai_on_message(wxai* ai, const uint8_t* msg, size_t len);
/* wx_get_messages로 꺼낸 묶음을 하나씩 나눠 넘긴다 */
void wxai_on_messages(wxai* ai, const uint8_t* buf, size_t len);

/* 마지막 요청에 대한 응답. WXAI_ANSWER면 picks[0..*n)을 채운다(cap보다 많으면 WXAI_GIVE_UP) */
int wxai_respond(wxai* ai, uint32_t* picks, size_t cap, size_t* n);

/* executor 오류(로드 실패·실행 중 Lua 오류). 없으면 빈 문자열. 실행 중 오류가 나면 그 요청은 점수 함수로 답한다 */
const char* wxai_error(const wxai* ai);

/* 통계: 이 AI가 낸 응답 중 거부된 수 */
uint64_t wxai_rejections(const wxai* ai);

/* 판단 보기: 마지막으로 낸 답(wxai_respond가 WXAI_ANSWER)의 선택지별 점수 나눔. 행동 고르기(SELECT_ACTION)와 카드 고르기 등.
   rule = 규칙 점수(카드 고르기는 기본 판단이 고르면 10), table = 카드 점수표, combo = 연계, model = 고르기 모델, exec = executor 가산점.
   direct = executor가 점수 없이 직접 답했다(고른 것만 나온다). 판단이 아닌 답(재시도·무작위)이면 0 */
typedef struct wxai_explain_row {
  uint32_t option;  /* 요청의 선택지 번호 */
  uint8_t picked, direct;
  double rule, table, combo, model, exec, total;
} wxai_explain_row;
/* 줄 수. cap이 모자라면 쓰지 않고 줄 수만 */
size_t wxai_explain(wxai* ai, wxai_explain_row* out, size_t cap);

/* 판 특징(판 평가 함수 V의 입력): 지금 이 AI의 뷰로 계산해 out에 쓴다. 특징 수(cap이 모자라면 쓰지 않는다) */
size_t wxai_features(wxai* ai, float* out, size_t cap);
const char* wxai_feature_name(size_t i);
/* 마지막으로 고른 행동(SELECT_ACTION)의 종류(WX_ACT_*)와 학습 칸의 카드 cid(없으면 0, 【起】는 능력 문장이 적힌 카드). 아직 안 읽은 것이 있으면 1을 돌려주고 비운다(밸류 학습 기록용) */
int wxai_take_action(wxai* ai, uint8_t* kind, uint32_t* cid);
/* 지금 요청의 선택지 수. i < 수이면 그 선택지의 종류(SELECT_ACTION의 WX_ACT_*)와 학습 칸의 카드 cid(없으면 0)를 채운다(갈라 보기용). 【起】는 능력 문장이 적힌 카드(키가 준 【起】은 키) */
size_t wxai_option_info(wxai* ai, size_t i, uint8_t* kind, uint32_t* cid);
/* 갈라 보기: AI의 답 대신 다른 행동(종류·cid)을 냈을 때 AI가 기억하는 「이 턴의 직전 행동」을 그것으로 바꾼다(연계 보너스) */
void wxai_override_action(wxai* ai, uint8_t kind, uint32_t cid);
/* 갈라 보기(카드 고르기): 지금 요청의 i번 선택지 카드 핸들과 고르기 칸 종류(32 + 힌트 = 내 카드, 96 + 힌트 = 상대 카드,
   행동 태그를 알면 128 + 태그 = 내 카드, 192 + 태그 = 상대 카드. 배우지 않으면 0) */
uint8_t wxai_option_pick(wxai* ai, size_t i, uint32_t* handle);
/* 고르기 특징(A5k): 지금 요청의 i번 선택지 카드를 판과 견준 특징을 out에 쓴다. 특징 수(cap이 모자라면 쓰지 않는다). 배우지 않는 선택지면 모두 0 */
size_t wxai_pick_features(wxai* ai, size_t i, float* out, size_t cap);
const char* wxai_pick_feature_name(size_t i);
/* 선택지 특징(ai-design 3-6 행동 이득 모델): 지금 요청의 i번 선택지를 행동 고르기·카드 고르기 공통 특징으로. 특징 수(cap이 모자라면 쓰지 않는다) */
size_t wxai_option_features(wxai* ai, size_t i, float* out, size_t cap);
const char* wxai_option_feature_name(size_t i);
/* 행동 태그(1~63): 효과 처리 기록(wx_trace)의 함수 이름 → 태그(모르면 0), 태그 이름(「배니시」 등, 0은 빈 문자열),
   한 고르기에 불린 함수들과 횟수 → 그 고르기의 태그(옮기기 > 상태 > 파워 > 효과 부여 > 공개 순, 0 = 모름) */
int wxai_tag_of(const char* func);
const char* wxai_tag_name(int tag);
int wxai_pick_tag(const char* const* funcs, const int* counts, size_t n);

/* 지금 요청의 토큰(picked[i]가 0이 아니면 i번 선택지를 이미 고른 것으로 표시, NULL이면 없음). 토큰 수(cap이 모자라면 쓰지 않는다) */
size_t wxai_tokens(wxai* ai, const uint8_t* picked, size_t n_picked, wxai_token* out, size_t cap);
/* 마지막으로 낸 답의 선택지 번호(고른 순서대로). 개수(cap이 모자라면 쓰지 않는다) */
size_t wxai_answer_indices(wxai* ai, uint32_t* out, size_t cap);
/* 마지막 답이 신경망 정책의 답이면 1, log 확률(뽑은 차례마다 합)과 가치를 채운다 */
int wxai_policy_info(wxai* ai, float* logp, float* value);
/* 마지막 신경망 답의 차례별 log 확률(고른 순서, 「그만」을 골랐으면 마지막에 그것, stopped = 1). 개수(cap이 모자라면 쓰지 않는다). 신경망의 답이 아니면 0 */
size_t wxai_policy_steps(wxai* ai, float* out, size_t cap, int* stopped);

/* 기본 가중치(ai/src/ai_weights.h의 v0)를 {"weights": {...}} JSON으로. 학습(--train)이 흔들 이름 목록. 쓴 바이트 수(cap이 모자라면 필요한 크기) */
size_t wxai_default_weights(char* out, size_t cap);

/* 케이스용: 지금 판에서 그 카드(상대 카드)의 위협 점수, 내 센터 루리그의 유효 리미트 */
double wxai_debug_threat(wxai* ai, uint32_t handle);
int wxai_debug_limit(wxai* ai);
/* 확인 표용: 그 카드(아츠)의 효과 프로필 설명(「비움×1, 다운×2 [가변]」 등). 쓴 바이트 수 */
size_t wxai_debug_arts(wxai* ai, uint32_t cid, char* out, size_t cap);

#ifdef __cplusplus
}
#endif

#endif
