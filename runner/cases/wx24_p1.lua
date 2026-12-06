-- WX24-P1 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, ART, BLUE = 100, 101, 102, 103  -- ART: 루리그 트래시에 둘 아츠(능력 없음)

local function p1(t, center)
  t:start{db = true, seed = 1}
  for i = 1, 86 do N[("%03d"):format(i)] = t:no(("WX24-P1-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:card{cid = ART, type = TYPE_ARTS, color = COLOR_WHITE, cost = "{C}", timing = TIMING_MAIN}
  t:card{cid = BLUE, power = 1000, level = 1, color = COLOR_BLUE}
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  return t:put(center or t:no("WXDi-D01-004"), 0, "lrig_center")
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다(메인·어택 전·방어는 끝내기, 어택은 하지 않는다)
local function drive(t, want)
  for _ = 1, 80 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want then return r end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

-- ── 【シュート】 055 中装　ライジョー ──

local function raijo(t, with_arm)
  p1(t)
  local a = t:put(N["055"], 0, "signi_left")
  if with_arm then t:put(N["051"], 0, "signi_center") end  -- 小装　ラウンド(＜アーム＞)
  local o = t:put(OPP, 1, "signi_right")  -- a의 정면
  main(t, 0)
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_ATTACK_SIGNI) and t:answer(a))
  drive(t, HINT_ATTACK_LRIG)
  return o
end

case("P1-055: 다른 ＜アーム＞가 있으면 【シュート】 — 배틀로 바니시한 상대 시그니는 에나 대신 트래시", "WX24-P1-039 FAQ 1, WX24-P1-055", function(t)
  t:expect(t:is_in(raijo(t, true), 1, "trash"), "트래시로")
end)

case("P1-055: 다른 ＜アーム＞가 없으면 【シュート】가 없어 에나로", "WX24-P1-055", function(t)
  t:expect(t:is_in(raijo(t, false), 1, "ena"), "에나로")
end)

-- ── 【リミットアッパー】 031 プロフィット・エンハンス ──

case("P1-031: 【リミットアッパー】 — 루리그가 1체이고 레벨 3 이상이면 リミット＋2, 두 번 놓아도 1개", "WX24-P1-031 FAQ 1", function(t)
  local mc = p1(t, N["011"])  -- 月日の巫女　タマヨリヒメ(레벨 3, リミット 6)
  local a1 = t:put(N["031"], 0, "lrig_deck")
  local a2 = t:put(N["031"], 0, "lrig_deck")
  main(t, 0)
  t:expect(t:limit(mc) == 6, "놓기 전 6")
  t:expect(t:answer(t:action(ACT_USE, a1)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:limit(mc) == 8, "1체·레벨 3이면 8")
  t:expect(t:answer(t:action(ACT_USE, a2)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:limit(mc) == 8, "두 번째는 아무 일도 없다")
end)

case("P1-031: 【リミットアッパー】 — 루리그가 3체면 리밋이 늘지 않는다", "WX24-P1-031 FAQ 1", function(t)
  local mc = p1(t, N["011"])
  t:put(t:no("WXDi-P16-029"), 0, "lrig_assist_left")
  local a1 = t:put(N["031"], 0, "lrig_deck")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, a1)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:limit(mc) == 6, "루리그 2체 이상이면 그대로")
end)

-- ── 《リコレクトアイコン》 006 フローズン・ギア ──

local function frozen_gear(t, arts)
  p1(t)
  for _ = 1, arts do t:put(ART, 0, "lrig_trash") end
  local g = t:put(N["006"], 0, "lrig_deck")
  local o1 = t:put(OPP, 1, "signi_left")
  local o2 = t:put(OPP, 1, "signi_right")
  t:fill(BLUE, 0, "ena", 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_PRE_ATTACK)
  t:expect(r and t:answer(t:action(ACT_USE, g)), "어택 페이즈에 쓴다")
  -- 대상은 o1, 리콜렉트의 추가 대상은 o2(후보에 있으면 그것을 고른다)
  local want = {o1, o2}
  for _ = 1, 40 do
    t:step()
    local q = t:request()
    if not q or q.hint == HINT_ATTACK_SIGNI or q.hint == HINT_ATTACK_LRIG then break end
    local picked = false
    for i, x in ipairs(want) do
      for _, o in ipairs(q.options or {}) do
        if o == x then t:answer(x) table.remove(want, i) picked = true break end
      end
      if picked then break end
    end
    if not picked then
      local pass = (q.hint == HINT_MAIN or q.hint == HINT_PRE_ATTACK or q.hint == HINT_DEFENSE) and t:action(ACT_END)
      if pass then t:answer(pass) else t:answer(table.unpack(q.options, 1, math.max(q.min, 1))) end
    end
  end
  return o1, o2
end

case("P1-006: 리콜렉트 ［4장 이상］이면 추가 대상도 다운(상대 패가 없어 버리지 못한다)", "WX24-P1-006 FAQ 1", function(t)
  local o1, o2 = frozen_gear(t, 4)
  t:expect(t:flags(o1) & CF_DOWN ~= 0 and t:flags(o2) & CF_DOWN ~= 0, "둘 다 다운")
end)

case("P1-006: 리콜렉트 — 쓰는 중인 이 아츠는 세지 않는다(루리그 트래시 3장이면 추가 없음)", "WX24-P1-006 FAQ 1", function(t)
  local o1, o2 = frozen_gear(t, 3)
  t:expect(t:flags(o1) & CF_DOWN ~= 0 and t:flags(o2) & CF_DOWN == 0, "대상만 다운")
end)

-- ── 【ランサー（パワー5000以下のシグニ）】 072 幻闘獣　ミャオ ──

case("P1-072: 【ランサー（パワー5000以下）】 — 파워 5000 이하 시그니를 배틀로 바니시하면 크러시", "WX24-P1-072 FAQ 1", function(t)
  p1(t)
  local m = t:put(N["072"], 0, "hand")
  local o = t:put(FILL, 1, "signi_right")  -- 파워 1000
  t:fill(FILL, 0, "ena", 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_PLAY, m, "signi_left")))
  t:expect(drive(t, HINT_MAIN), "【出】《無》를 내고 랜서를 얻는다")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_ATTACK_SIGNI) and t:answer(m))
  drive(t, HINT_ATTACK_LRIG)
  t:expect(t:is_in(o, 1, "ena"), "바니시")
  t:expect(t:count(1, "life_cloth") == 4, "라이프 클로스 1장 크러시")
end)
