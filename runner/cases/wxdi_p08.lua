-- WXDi-P08 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, DRAWER = 100, 101, 110

local function p08(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 81 do N[("%03d"):format(i)] = t:no(("WXDi-P08-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs or {"WXDi-D01-004"}) do
    if no ~= "" then out[i] = t:put(t:no(no), 0, zones[i]) end
  end
  return table.unpack(out)
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- 「【出】：DRAWN = true」 시그니(레벨 1)
local function drawer(t)
  t:card{cid = DRAWER, power = 1000, level = 1, color = COLOR_RED}
  t:script(DRAWER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function() DRAWN=true end)
  c:RegisterEffect(e1)
end]])
end

-- ── 044 翠将姫　ヒデヨシ ──

case("P08-044: 상대 시그니의 【出】이 발동할 때 아래 2장을 트래시에 두면 그 능력은 아무것도 하지 않는다", "WXDi-P08-044 FAQ 1", function(t)
  for _, veto in ipairs{true, false} do
    p08(t)
    drawer(t)
    local h = t:put(N["044"], 0, "signi_center")
    t:put_under(t:put(FILL, 0, "trash"), h)
    t:put_under(t:put(FILL, 0, "trash"), h)
    local d = t:put(DRAWER, 1, "hand")
    main(t, 1)
    t:expect(t:answer(t:action(ACT_PLAY, d, "signi_left")))
    t:expect(t:wait(HINT_SCRIPT) and t:request().player == 0, "히데요시 쪽에 묻는다")
    t:answer(veto and 1 or 0)
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:global("DRAWN") == (not veto or nil), "처리 " .. tostring(t:global("DRAWN")))
    t:expect(t:count(0, "trash") == (veto and 2 or 0), "아래 카드 " .. t:count(0, "trash"))
  end
end)

case("P08-044: 아래 카드가 1장이면 쓸 수 없다", "WXDi-P08-044 FAQ 3", function(t)
  p08(t)
  drawer(t)
  local h = t:put(N["044"], 0, "signi_center")
  t:put_under(t:put(FILL, 0, "trash"), h)
  local d = t:put(DRAWER, 1, "hand")
  main(t, 1)
  t:expect(t:answer(t:action(ACT_PLAY, d, "signi_left")))
  t:expect(t:wait(HINT_MAIN) and t:global("DRAWN") == true, "묻지 않고 처리")
end)

-- ── 054 聖天　ヘスチア ──

case("P08-054: 어택 데미지를 받는 대신 이 시그니를 트래시에", "WXDi-P08-054 FAQ 1", function(t)
  p08(t)
  local h = t:put(N["054"], 0, "signi_left")
  local a = t:put(OPP, 1, "signi_center")  -- 정면(내 쪽 가운데)이 비어 있다
  t:begin(1, PHASE_ATTACK)
  local asked = false
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r then break end
    if r.hint == HINT_ATTACK_SIGNI and r.player == 1 then t:answer(a)
    elseif r.hint == HINT_SCRIPT and r.player == 0 then
      asked = true
      t:answer(1)
      t:step()
      break
    else
      local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
      if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    end
  end
  t:expect(asked, "데미지 받을 때 묻는다")
  t:expect(t:is_in(h, 0, "trash") and t:count(0, "life_cloth") == 5, "대신 트래시 " .. t:count(0, "life_cloth"))
end)

-- ── 009 結団の決断　アン＝サード ──

case("P08-009: 가장 높은 파워의 시그니를 모두 패로(대상이 아니라 【シャドウ】도)", "WXDi-P08-009 FAQ 1", function(t)
  p08(t, {"WXDi-P08-009"})
  t:card{cid = 111, power = 8000, level = 2, color = COLOR_RED}
  local a = t:put(111, 1, "signi_left")
  local b = t:put(111, 1, "signi_center")
  local o = t:put(OPP, 1, "signi_right")
  t:single(a, EFFECT_SHADOW, 0, 1)
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, t:center(0), 1)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(a, 1, "hand") and t:is_in(b, 1, "hand") and t:is_in(o, 1, "signi_right"), "8000 둘만")
end)
