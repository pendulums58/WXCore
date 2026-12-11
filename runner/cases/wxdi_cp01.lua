-- WXDi-CP01(にじさんじ DIVA) 카드 스크립트 + API 3.35 케이스. 근거: 카드별 FAQ(cards.json), 카드 텍스트

local N = {}
local FILL, OPP8 = 100, 101

local function cp01(t)
  t:start{db = true, seed = 1}
  for i = 1, 51 do N[("%03d"):format(i)] = t:no(("WXDi-CP01-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP8, 8000, COLOR_RED, 2)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 15)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
end

local function drive(t, want, player, attacker)
  for _ = 1, 200 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if (r.hint == HINT_ATTACK_LRIG or r.hint == HINT_ATTACK_SIGNI) and r.player == attacker and #r.options > 0 then
      t:answer(r.options[1])
      goto next
    end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- ── コラボライバー(배리어 칸 2) ──

case("CP01-006: 「コラボライバー１人とコラボする」는 ライバー가 있어야 쓰고, 1개를 쓴다", "WXDi-CP01-006 FAQ 1", function(t)
  for _, livers in ipairs{0, 2} do
    cp01(t)
    local a = t:put(N["006"], 0, "lrig_center")
    t:fill(FILL, 0, "ena", 2)
    local o = t:put(OPP8, 1, "signi_center")
    if livers > 0 then t:gain_barrier(0, 2, livers) end
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    -- 【起】 순서: 콜라보(0), 《ゲーム１回》(1). ライバー가 없으면 《ゲーム１回》 하나만
    if livers == 0 then
      t:expect(not t:action(ACT_ABILITY, a, 1), "ライバー 0개면 콜라보 【起】는 쓸 수 없다")
    else
      t:expect(t:action(ACT_ABILITY, a, 1), "ライバー가 있으면 쓸 수 있다")
      t:answer(t:action(ACT_ABILITY, a, 0))
      drive(t, HINT_MAIN, 0)
      t:expect(t:barrier(0, 2) == 1, "ライバー 1개를 썼다: " .. t:barrier(0, 2))
      t:expect(t:is_in(o, 1, "hand"), "파워 12000 이하 시그니를 패로")
    end
  end
end)

case("CP01-005: 가드 대신 《無》 + コラボ 1인(GUARD_COST_SCRIPT)", "WXDi-CP01-005 FAQ 2", function(t)
  cp01(t)
  t:put(N["005"], 0, "lrig_center")
  t:fill(FILL, 0, "ena", 1)
  t:gain_barrier(0, 2, 1)
  t:begin(1, PHASE_ATTACK)
  local r = drive(t, HINT_SCRIPT, 0, 1)
  t:expect(r, "가드 카드가 없어도 대신 가드할지 묻는다")
  t:answer(1)
  drive(t, HINT_ENA_CHARGE, 0, 1)
  t:expect(t:count(0, "life_cloth") == 5, "가드했다: life=" .. t:count(0, "life_cloth"))
  t:expect(t:barrier(0, 2) == 0 and t:count(0, "trash") == 1, "ライバー·《無》를 냈다")
end)

case("CP01-005: ライバー가 없으면 대신 가드를 묻지 않는다", "WXDi-CP01-005", function(t)
  cp01(t)
  t:put(N["005"], 0, "lrig_center")
  t:fill(FILL, 0, "ena", 1)
  t:begin(1, PHASE_ATTACK)
  local asked = false
  for _ = 1, 50 do
    t:step()
    local r = t:request()
    if not r or (r.hint == HINT_ENA_CHARGE and r.player == 0) then break end
    if r.hint == HINT_SCRIPT then asked = true end
    if r.hint == HINT_ATTACK_LRIG and r.player == 1 and #r.options > 0 then t:answer(r.options[1])
    elseif t:action(ACT_END) then t:answer(t:action(ACT_END))
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(not asked, "묻지 않는다")
  t:expect(t:count(0, "life_cloth") == 4, "데미지: life=" .. t:count(0, "life_cloth"))
end)

-- ── label 1 EFFECT_CRUSH_SUBSTITUTE: ライフクロス１枚마다 대신 ──

local function hide_card(t, cid)
  t:card{cid = cid, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(cid, [[
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD)
  g:SetCode(EFFECT_CRUSH_SUBSTITUTE)
  g:SetLabel(1)
  g:SetRange(LOCATION_SZONE)
  g:SetTargetRange(1,0)
  g:SetTarget(function(e2,x) return x:IsSigni() and x:GetControler()~=e2:GetHandlerPlayer() end)
  g:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp2,LOCATION_MDECK,0,nil):GetCount()>=5*(ev+1) end
    Duel.SendToTrash(Duel.GetDecktopGroup(tp2,5),REASON_EFFECT)
  end)
  c:RegisterEffect(g)
end]])
end

case("CP01-023: 【ダブルクラッシュ】 두 장을 각각 대신(덱 10장)", "WXDi-CP01-023 FAQ 1", function(t)
  cp01(t)
  hide_card(t, 909951)
  t:put(909951, 0, "signi_left")
  local x = t:put(OPP8, 1, "signi_center")
  t:grant(x, EFFECT_DOUBLE_CRUSH, 0, 0)
  t:begin(1, PHASE_ATTACK)
  local n = 0
  for _ = 1, 2 do
    local r = drive(t, HINT_SCRIPT, 0, 1)
    if r then
      n = n + 1
      t:answer(1)
    end
  end
  t:expect(n == 2, "두 번 묻는다: " .. n)
  drive(t, HINT_ATTACK_LRIG, 1)
  t:expect(t:count(0, "life_cloth") == 5, "크러시 없음: life=" .. t:count(0, "life_cloth"))
  t:expect(t:count(0, "main_deck") == 5, "덱 10장을 트래시: deck=" .. t:count(0, "main_deck"))
end)

case("CP01-023: 덱이 5~9장이면 한 장만 대신(나머지 한 장은 크러시)", "WXDi-CP01-023 FAQ 1·2", function(t)
  cp01(t)
  hide_card(t, 909952)
  t:put(909952, 0, "signi_left")
  for _ = 1, 8 do t:move(t:cards(0, "main_deck")[1], 0, "trash") end
  local x = t:put(OPP8, 1, "signi_center")
  t:grant(x, EFFECT_DOUBLE_CRUSH, 0, 0)
  t:begin(1, PHASE_ATTACK)
  t:expect(drive(t, HINT_SCRIPT, 0, 1), "첫 장")
  t:answer(1)
  drive(t, HINT_ATTACK_LRIG, 1)
  t:expect(t:count(0, "life_cloth") == 4, "한 장만 크러시: life=" .. t:count(0, "life_cloth"))
  t:expect(t:count(0, "main_deck") == 2, "덱 5장을 트래시: deck=" .. t:count(0, "main_deck"))
end)

-- ── 리레이 피스 ──

case("CP01-004: 리레이 피스를 쓴 뒤에만 쓸 수 있다", "WXDi-CP01-004 FAQ 1, 001 FAQ 1", function(t)
  cp01(t)
  t:put(t:no("WXDi-CP01-056"), 0, "lrig_center")  -- 흰 리제(【ドリームチーム】白)
  t:put(t:no("WXDi-D01-009"), 0, "lrig_assist_left")
  t:put(t:no("WXDi-D01-006"), 0, "lrig_assist_right")
  local relay = t:put(N["001"], 0, "lrig_deck")
  local flash = t:put(N["004"], 0, "lrig_deck")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(not t:action(ACT_USE, flash), "리레이 피스 전에는 못 쓴다")
  t:answer(t:action(ACT_USE, relay))
  drive(t, HINT_MAIN, 0)
  -- 피스는 한 턴에 하나라 다음 내 턴에(이 게임 동안 쓴 기록은 남는다)
  t:answer(t:action(ACT_END))
  t:expect(drive(t, HINT_MAIN, 0), "다음 내 턴")
  t:expect(t:action(ACT_USE, flash), "리레이 피스 뒤에는 쓸 수 있다")
end)
