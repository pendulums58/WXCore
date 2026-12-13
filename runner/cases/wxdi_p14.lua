-- WXDi-P14 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, OPP2, OPP3 = 100, 101, 102, 103  -- OPP: 레벨 1, OPP2: 레벨 2, OPP3: 레벨 3

local function p14(t, center)
  t:start{db = true, seed = 1}
  for i = 1, 90 do N[("%03d"):format(i)] = t:no(("WXDi-P14-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(OPP2, 5000, COLOR_RED, 2)
  t:signi(OPP3, 10000, COLOR_RED, 3)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  local oc = t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local mc = t:put(center or t:no("WXDi-D01-004"), 0, "lrig_center")
  return mc, oc
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다(메인·어택 전·방어는 끝내기, 어택은 하지 않는다).
-- on(r)이 true면 그 요청은 on이 답했다
local function drive(t, want, on)
  for _ = 1, 80 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want then return r end
    if on and on(r) then goto next end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- 시험용 카드: 【起】(코스트 없음)으로 op를 한다. extra는 initial_effect에 더할 본문
local function tester(t, cid, op, extra)
  t:card{cid = cid, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(cid, ([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) %s end)
  c:RegisterEffect(e1)
  %s
end]]):format(op or "", extra or ""))
end

-- ── TK02 フェゾーネマジック・烈火 ──

case("P14-TK02: 스펠/クラフト는 메인 페이즈에 루리그 덱에서 쓰고, 쓴 뒤 게임에서 제외", "WXDi-P14-TK02 FAQ 1", function(t)
  p14(t)
  local sp = t:put(t:no("WXDi-P14-TK02"), 0, "lrig_deck")
  local o = t:put(OPP, 1, "signi_left")
  t:fill(FILL, 0, "ena", 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, sp)), "루리그 덱에서 쓴다")
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:is_in(o, 1, "ena"), "바니시")
  t:expect(t:is_in(sp, 0, "exclude"), "트래시 대신 제외")
end)

-- ── 071 憧憬へ前進　アキノ ──

case("P14-071: 엑시드 4로 フェゾーネマジック 2종을 1장씩 루리그 덱에", "WXDi-P14-071 FAQ 1", function(t)
  local mc = p14(t, t:no("WXDi-P14-071"))
  for _ = 1, 4 do t:put_under(t:put(t:no("WXDi-D01-001"), 0, "lrig_deck"), mc) end
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, mc, 1)))
  t:expect(drive(t, HINT_MAIN))
  local got = {}
  for _, x in ipairs(t:cards(0, "lrig_deck")) do got[t:cid(x)] = (got[t:cid(x)] or 0) + 1 end
  local kinds = 0
  for cid = 5859, 5863 do if got[cid] then kinds = kinds + 1; t:expect(got[cid] == 1, "같은 종류는 1장") end end
  t:expect(kinds == 2, "2종류 " .. kinds)
end)

-- ── 068 幻蟲　ミュウ//フェゾーネ ──

case("P14-068: 상대는 중앙 시그니 존에 레벨 3 이상 시그니를 새로 배치할 수 없다(왼쪽·레벨 2는 된다)", "WXDi-P14-068 FAQ 1", function(t)
  p14(t)
  t:put(N["068"], 0, "signi_left")
  local a, b = t:put(OPP3, 1, "hand"), t:put(OPP2, 1, "hand")
  main(t, 1)
  t:expect(t:action(ACT_PLAY, a, "signi_center") == nil, "레벨 3은 중앙에 못 낸다")
  t:expect(t:action(ACT_PLAY, a, "signi_left") ~= nil, "왼쪽은 된다")
  t:expect(t:action(ACT_PLAY, b, "signi_center") ~= nil, "레벨 2는 중앙에 낸다")
end)

case("P14-068: 자리 바꾸기로도 레벨 3을 중앙에 둘 수 없어 바꾸기는 실패", "WXDi-P14-068 FAQ 2", function(t)
  p14(t)
  tester(t, 909801, [[
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
    local a=g:Filter(function(x) return x:GetLevel()==3 end,nil):GetFirst()
    local b=g:Filter(function(x) return x:GetLevel()==2 end,nil):GetFirst()
    SWAP=Duel.SwapSigni(a,b)]])
  t:put(N["068"], 0, "signi_left")
  local h = t:put(909801, 0, "signi_right")
  local a = t:put(OPP3, 1, "signi_left")
  local b = t:put(OPP2, 1, "signi_center")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:global("SWAP") == false, "바꾸지 못한다")
  t:expect(t:is_in(a, 1, "signi_left") and t:is_in(b, 1, "signi_center"), "그대로")
end)

-- ── 048 ドライ＝ハナレ//フェゾーネ ──

case("P14-048: 상대 【常】 능력의 ＋는 막고, 상대 효과(【常】이 아닌)의 ＋는 막지 않는다", "WXDi-P14-048 FAQ 1", function(t)
  p14(t)
  tester(t, 909802, nil, [[
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x~=e:GetHandler() end)
  e2:SetValue(2000)
  c:RegisterEffect(e2)]])
  t:put(N["048"], 0, "signi_left")
  t:put(909802, 1, "signi_left")
  local x = t:put(OPP, 1, "signi_center")
  main(t, 0)
  t:expect(t:power(x) == 3000, "【常】의 ＋2000은 막는다 " .. t:power(x))
  t:single(x, EFFECT_UPDATE_POWER, 1000, 1)
  t:expect(t:power(x) == 4000, "효과의 ＋1000은 된다 " .. t:power(x))
end)

-- ── 058 小罠　あや//フェゾーネ ──

local function aya(t, trash_card)
  p14(t)
  local a = t:put(N["058"], 0, "signi_left")
  t:add_coin(0, 2)
  local o = t:put(OPP, 1, "signi_left")
  local y = t:put(trash_card, 1, "trash")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, a, 0)))
  t:expect(drive(t, HINT_MAIN))
  return o, y
end

case("P14-058: 레벨이 같으면 장의 시그니와 트래시의 시그니 자리를 바꾼다(업 상태로 나온다)", "WXDi-P14-058 FAQ 2", function(t)
  local o, y = aya(t, OPP)
  t:expect(t:is_in(o, 1, "trash"), "장의 시그니는 트래시로")
  t:expect(t:is_in(y, 1, "signi_left"), "트래시의 시그니가 그 존에")
  t:expect(t:flags(y) & CF_DOWN == 0, "업 상태")
end)

case("P14-058: 레벨이 다르면 아무 일도 없다", "WXDi-P14-058", function(t)
  local o, y = aya(t, OPP2)
  t:expect(t:is_in(o, 1, "signi_left") and t:is_in(y, 1, "trash"), "그대로")
end)

-- ── 027 ミルルン☆フラッシュ ──

-- 트래시의 레벨 1·2·3 시그니 3장을 모두 덱에 넣고(n = 3), 상대 시그니 a·b 중에서 레벨 합계 3이 되게 고른다
local function flash(t, la, lb)
  p14(t)
  t:put(N["024"], 0, "lrig_assist_left")
  local g = t:put(N["027"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 5)
  for _, x in ipairs{OPP, OPP2, OPP3} do t:put(x, 0, "trash") end
  local a, b = t:put(la, 1, "signi_left"), t:put(lb, 1, "signi_center")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
  t:expect(drive(t, HINT_MAIN, function(r)
    if r.player ~= 0 or r.hint ~= HINT_TARGET then return false end
    -- 트래시에는 에나로 낸 FILL도 있다(같은 이름이라 하나만): 레벨 1·2·3만, 상대 시그니는 모두
    local pick = {}
    for _, x in ipairs(r.options) do if t:cid(x) ~= FILL then pick[#pick + 1] = x end end
    return t:answer(table.unpack(pick)) or true
  end), "멈추지 않는다")
  return a, b
end

case("P14-027: 레벨 합계가 덱에 넣은 장수와 같아지게 고른다", "WXDi-P14-027 FAQ 1", function(t)
  local a, b = flash(t, OPP, OPP2)
  t:expect(t:count(0, "trash") == 5, "레벨 1·2·3 3장은 덱에(에나로 낸 5장만 남는다) " .. t:count(0, "trash"))
  t:expect(t:flags(a) & CF_DOWN ~= 0 and t:flags(b) & CF_DOWN ~= 0, "레벨 1 + 2 = 3")
end)

case("P14-027: 합계를 맞출 수 없으면 대상으로 하지 않는다(하나만 고를 수 없다)", "WXDi-P14-027 FAQ 1", function(t)
  local a, b = flash(t, OPP2, OPP2)
  t:expect(t:flags(a) & CF_DOWN == 0 and t:flags(b) & CF_DOWN == 0, "레벨 2 둘로는 3이 안 된다")
end)

case("P14-048: 상대 시그니 자신에게 인쇄된 【常】의 ＋도 막는다(緑子//フェゾーネ의 ＋4000)", "WXDi-P14-048 텍스트, 사용자 결정 2026-12-14", function(t)
  p14(t)
  t:put(N["048"], 0, "signi_left")
  local m = t:put(N["063"], 1, "signi_center")
  t:card{cid = 909803, power = 1000, level = 1, color = COLOR_GREEN}
  t:fill(909803, 1, "ena", 3)
  main(t, 0)
  t:expect(t:power(m) == 3000, "＋4000이 붙지 않는다 " .. t:power(m))
end)

case("P14-048 대조: ハナレ가 없으면 緑子//フェゾーネ는 ＋4000", "WXDi-P14-063", function(t)
  p14(t)
  local m = t:put(N["063"], 1, "signi_center")
  t:card{cid = 909803, power = 1000, level = 1, color = COLOR_GREEN}
  t:fill(909803, 1, "ena", 3)
  main(t, 0)
  t:expect(t:power(m) == 7000, "＋4000 " .. t:power(m))
end)
