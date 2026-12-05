-- WXDi-P09 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 WXDi-D01-004
local function p09(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 84 do N[("%03d"):format(i)] = t:no(("WXDi-P09-%03d"):format(i)) end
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

-- 다음 메인까지 요청에 답한다(고르기는 첫 후보, 예/아니오는 yes)
local function drive(t)
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

local THREE = {"WXDi-D01-004", "WXDi-D01-006", "WXDi-D01-008"}  -- 녹·적·청(【ドリームチーム】 3색), 왼쪽 어시스트는 タウィル 레벨 1

-- 왼쪽 어시스트 위에 그로우할 タウィル 어시스트(레벨 lv, 그로우 코스트 grow)
local function assist(t, cid, lv, grow)
  t:card{cid = cid, type = TYPE_ASSIST_LRIG, level = lv, limit = 1, lrig_types = {"タウィル"}, color = COLOR_RED,
         grow = grow, timing = TIMING_MAIN}
  return t:put(cid, 0, "lrig_deck")
end

-- ── 001 ブレイブリー・ヒロインズ ──

case("P09-001: 다음 그로우(어시스트도) 코스트가 《無×4》 줄어든다", "WXDi-P09-001 FAQ 1", function(t)
  p09(t, THREE)
  local pc = t:put(N["001"], 0, "lrig_deck")
  local g = assist(t, 120, 2, "{C}{C}{C}{C}{C}")
  t:fill(FILL, 0, "ena", 3)
  main(t)
  t:expect(t:answer(t:action(ACT_USE, pc)) and drive(t))
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")) and drive(t))
  t:expect(t:is_in(g, 0, "lrig_assist_left") and t:count(0, "ena") == 2, "《無×1》만 " .. t:count(0, "ena"))
end)

case("P09-001: 《無》가 없는 그로우에도 쓰여 그다음 그로우는 줄지 않는다", "WXDi-P09-001 FAQ 2", function(t)
  p09(t, THREE)
  local pc = t:put(N["001"], 0, "lrig_deck")
  local g1 = assist(t, 120, 2, "")
  local g2 = assist(t, 121, 3, "{C}{C}{C}{C}{C}")
  t:fill(FILL, 0, "ena", 5)
  main(t)
  t:expect(t:answer(t:action(ACT_USE, pc)) and drive(t))
  t:expect(t:answer(t:action(ACT_GROW, g1, "lrig_assist_left")) and drive(t))
  t:expect(t:answer(t:action(ACT_GROW, g2, "lrig_assist_left")) and drive(t))
  t:expect(t:is_in(g2, 0, "lrig_assist_left") and t:count(0, "ena") == 0, "《無×5》 그대로 " .. t:count(0, "ena"))
end)

-- ── 039 紅将姫　リル//メモリア ──

case("P09-039: 이 턴에 코인을 냈으면 어택 페이즈 개시 시 바니시", "WXDi-P09-039 FAQ 3", function(t)
  for _, paid in ipairs{true, false} do
    p09(t)
    t:put(N["039"], 0, "signi_center")
    local o = t:put(OPP, 1, "signi_left")
    t:put(FILL, 1, "lrig_deck")
    t:add_coin(0, 1)
    main(t)
    if paid then t:expect(t:answer(t:action(ACT_ABILITY, t:cards(0, "signi_center")[1], 0)) and drive(t)) end
    t:expect(t:coins(0) == (paid and 0 or 1), "코인 " .. t:coins(0))
    t:expect(t:answer(t:action(ACT_END)))
    for _ = 1, 10 do
      t:step()
      local r = t:request()
      if not r or r.hint ~= HINT_SCRIPT and r.hint ~= HINT_USE_TRIGGER and r.hint ~= HINT_TARGET then break end
      t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
    end
    t:expect(t:is_in(o, 1, paid and "ena" or "signi_left"), (paid and "바니시 " or "남는다 ") .. tostring(t:at(o)))
  end
end)

-- ── 045 惨之遊姫　ジンロウ ──

case("P09-045: 트래시에서 스스로 나온 턴이면 어택할 때 －10000", "WXDi-P09-045 FAQ 2", function(t)
  p09(t)
  local j = t:put(N["045"], 0, "trash")
  t:fill(FILL, 0, "hand", 3)
  t:card{cid = 112, power = 1000, level = 1, color = COLOR_BLACK}
  t:put(112, 0, "ena")
  t:card{cid = 111, power = 12000, level = 3, color = COLOR_RED}
  local o = t:put(111, 1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, j, 0)) and drive(t))
  t:expect(t:is_in(j, 0, "signi_center") or t:is_in(j, 0, "signi_left") or t:is_in(j, 0, "signi_right"), "장에 " .. tostring(t:at(j)))
  t:expect(t:answer(t:action(ACT_END)))
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r then break end
    if r.hint == HINT_ATTACK_SIGNI and r.player == 0 then t:answer(j)
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER then t:answer(1)
    elseif r.hint == HINT_TARGET then t:answer(o)
    elseif r.hint == HINT_PAY_ENA then t:answer(r.options[1]) break
    else
      local pass = (r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
      if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    end
  end
  t:step()
  t:expect(t:power(o) == 2000, "－10000 " .. tostring(t:power(o)))
end)

-- ── 066 中罠　あや//メモリア ──

case("P09-066: 패 1장을 루리그 존에 뒷면으로(주인만 본다), 얻은 【起】로 패에 되돌린다", "WXDi-P09-066 FAQ 1·4, 용어집: ルリグゾーン·公開領域", function(t)
  p09(t)
  local a = t:put(N["066"], 0, "signi_center")
  local x = t:put(FILL, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, a, 0)) and drive(t))
  t:expect(t:is_in(x, 0, "lrig_facedown"), "루리그 존 뒷면 " .. tostring(t:at(x)))
  t:expect(t:can_see(0, x) and not t:can_see(1, x), "주인만 본다")
  t:expect(t:answer(t:action(ACT_ABILITY, x, 0)) and drive(t))
  t:expect(t:is_in(x, 0, "hand"), "패로 " .. tostring(t:at(x)))
end)

case("P09-066: 시그니가 장을 떠나도 남고, 다음 상대 턴 종료 시 패에", "WXDi-P09-066 FAQ 3", function(t)
  p09(t)
  local a = t:put(N["066"], 0, "signi_center")
  local x = t:put(FILL, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, a, 0)) and drive(t))
  t:move(a, 0, "trash")
  t:expect(t:is_in(x, 0, "lrig_facedown"), "남는다 " .. tostring(t:at(x)))
  t:expect(t:answer(t:action(ACT_END)))
  local held_in_opp_turn = false
  for _ = 1, 200 do
    t:step()
    local r = t:request()
    if not r or t:is_in(x, 0, "hand") then break end
    if t:turn_player() == 1 and t:is_in(x, 0, "lrig_facedown") then held_in_opp_turn = true end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE or r.hint == HINT_ATTACK_SIGNI
      or r.hint == HINT_ATTACK_LRIG) and t:action(ACT_END)
    if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, r.min)) end
  end
  t:expect(held_in_opp_turn, "내 턴 끝에는 그대로")
  t:expect(t:is_in(x, 0, "hand"), "다음 상대 턴 끝에 패로 " .. tostring(t:at(x)))
end)
