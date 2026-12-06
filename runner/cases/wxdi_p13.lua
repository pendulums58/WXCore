-- WXDi-P13 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, SPELL, BLUE = 100, 101, 103, 104  -- SPELL: 스크립트 없는 스펠(코스트 《無》)

-- center: 상대 센터 루리그 카드 번호(기본 WXDi-D01-004 레벨 3)
local function p13(t, opp_center)
  t:start{db = true, seed = 1}
  for i = 1, 91 do N[("%03d"):format(i)] = t:no(("WXDi-P13-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:card{cid = SPELL, type = TYPE_SPELL, color = COLOR_WHITE, cost = "{C}", timing = TIMING_MAIN}
  t:card{cid = BLUE, power = 1000, level = 1, color = COLOR_BLUE}
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  local oc = t:put(t:no(opp_center or "WXDi-D01-004"), 1, "lrig_center")
  local mc = t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  return mc, oc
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

-- ── 029 サシェ・バラディ ──

case("P13-029: 다음 상대 메인 페이즈 동안 상대 센터 루리그의 리미트 －2. 음수가 되어도 트래시에 둘 시그니가 없으면 그대로", "WXDi-P13-029 FAQ 1, 용어집: リミット", function(t)
  local _, oc = p13(t, "WXDi-D01-001")
  t:put(N["027"], 0, "lrig_assist_left")
  local g = t:put(N["029"], 0, "lrig_deck")
  main(t, 0)
  t:expect(t:limit(oc) == 0, "내 턴에는 그대로 " .. t:limit(oc))
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
  local r = drive(t, HINT_MAIN)
  t:expect(r and t:turn_player() == 0 and t:limit(oc) == 0, "아직 내 턴")
  t:expect(t:answer(t:action(ACT_END)))
  r = drive(t, HINT_MAIN)
  t:expect(r and t:turn_player() == 1, "상대 메인 페이즈까지 진행(멈추지 않는다)")
  t:expect(t:limit(oc) == -2, "상대 메인 페이즈 동안 －2 " .. t:limit(oc))
end)

-- ── 045 幻水姫　アキノ//ディソナ ──

case("P13-045: 【起】 뒤 상대 시그니는 바니시되면 에나 대신 패로", "WXDi-P13-045 FAQ 1", function(t)
  p13(t)
  local a = t:put(N["045"], 0, "signi_left")
  local o = t:put(OPP, 1, "signi_right")  -- a의 정면
  t:fill(FILL, 0, "ena", 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, a, 0)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_ATTACK_SIGNI) and t:answer(a))
  drive(t, HINT_ATTACK_LRIG)
  t:expect(t:is_in(o, 1, "hand"), "바니시되어 패로")
end)

-- ── 072 羅原　ミルルン//ディソナ ──

case("P13-072: 각 턴 상대가 처음 쓰는 스펠만 코스트 《無》+1", "WXDi-P13-072", function(t)
  p13(t)
  t:put(N["072"], 0, "signi_left")
  local s1, s2 = t:put(SPELL, 1, "hand"), t:put(SPELL, 1, "hand")
  t:fill(FILL, 1, "ena", 3)
  main(t, 1)
  t:expect(t:answer(t:action(ACT_USE, s1)), "《無》《無》로 쓴다")
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:count(1, "ena") == 1, "2장 냈다 " .. t:count(1, "ena"))
  t:expect(t:action(ACT_USE, s2) ~= nil, "두 번째는 《無》 하나로 쓸 수 있다")
end)

-- ── 075 DEEP　FREEZE ──

case("P13-075: 다음 상대 업 페이즈에 패도 에나도 없으면 상대 센터 루리그는 업하지 않는다", "WXDi-P13-075 FAQ 1", function(t)
  local _, oc = p13(t, "WXDi-D01-001")  -- 능력 없는 레벨 0(턴 종료 시 에나를 늘리지 않는다)
  local sp = t:put(N["075"], 0, "hand")
  t:put(BLUE, 0, "ena")
  t:set_flags(oc, 1)  -- 다운
  main(t, 0)
  for _, x in ipairs(t:cards(1, "hand")) do t:move(x, 1, "trash") end  -- 상대 패를 비운다(버려서 피할 수 없게)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_MAIN)
  t:expect(r and t:turn_player() == 1)
  t:expect(t:flags(oc) & 1 == 1, "센터 루리그는 다운 그대로 ")
end)

case("P13-075: 업 페이즈에 패를 1장 버리면 센터 루리그는 업한다", "WXDi-P13-075 FAQ 1", function(t)
  local _, oc = p13(t)
  local sp = t:put(N["075"], 0, "hand")
  t:put(BLUE, 0, "ena")
  local h = t:put(FILL, 1, "hand")
  t:set_flags(oc, 1)  -- 다운
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_MAIN)
  t:expect(r and t:turn_player() == 1)
  t:expect(t:is_in(h, 1, "trash"), "패를 버렸다")
  t:expect(t:flags(oc) & 1 == 0, "센터 루리그는 업")
end)
