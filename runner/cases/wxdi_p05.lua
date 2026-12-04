-- WXDi-P05 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 WXDi-D01-004
local function p05(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 93 do N[("%03d"):format(i)] = t:no(("WXDi-P05-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏羅：宇宙"}}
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

-- 다음 메인(또는 힌트 stop)까지 요청에 답한다(고르기는 첫 후보, 예/아니오는 yes)
local function drive(t, stop)
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN or (stop and r.hint == stop) then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

local function has(list, x)
  for _, v in ipairs(list) do if v == x then return true end end
  return false
end

-- ── 016 ウムル＝トレ / 【ハスターリク】 ──

case("P05-016: 【ハスターリク】을 둔 존의 시그니는 내 어택 페이즈 개시 시, 상대가 패 1장도 《無》도 내지 않으면 바니시", "WXDi-P05-TK01A FAQ 1, WXDi-P05-016 FAQ 3", function(t)
  for _, place in ipairs{true, false} do
    local center = p05(t, {"WXDi-P05-016"})
    local os = {}
    for _, z in ipairs{"signi_left", "signi_center", "signi_right"} do os[#os + 1] = t:put(OPP, 1, z) end
    main(t)
    if place then
      t:expect(t:answer(t:action(ACT_ABILITY, center, 0)))
      t:expect(t:wait(HINT_ZONE))
      t:expect(t:answer(t:request().options[1]))
      t:expect(t:wait(HINT_MAIN))
    end
    local function left()
      local n = 0
      for _, o in ipairs(os) do if t:is_in(o, 1, "signi_left") or t:is_in(o, 1, "signi_center") or t:is_in(o, 1, "signi_right") then n = n + 1 end end
      return n
    end
    t:expect(left() == 3, "두기만 하면 그대로")
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(t:wait(HINT_MAIN) and t:turn_player() == 1)
    t:expect(left() == (place and 2 or 3), place and "상대에게 패·에나가 없어 그 존의 시그니만 바니시" or "놓지 않으면 그대로")
  end
end)

-- ── 082 凶魔 テューポーン (覚醒) ──

case("P05-082: 【出】 엑시드 3으로 각성하면 ＋7000, 장을 떠났다 오면 각성 상태가 아니다", "WXDi-P05-041 FAQ 1, WXDi-P05-082", function(t)
  local center = p05(t)
  t:card{cid = 121, type = TYPE_LRIG, level = 0, color = COLOR_BLACK, lrig_types = {"ムジカ"}}
  for _ = 1, 3 do t:put_under(t:put(121, 0, "lrig_deck"), center) end
  local x = t:put(N["082"], 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, x, "signi_center")))
  drive(t)
  t:expect(t:power(x) == 15000, "8000 ＋ 7000")
  t:expect(t:flags(x) & 128 ~= 0, "覚醒状態")
  t:move(x, 0, "hand")
  t:move(x, 0, "signi_left")
  t:expect(t:flags(x) & 128 == 0 and t:power(x) == 8000, "다른 영역에 갔다 오면 각성 상태가 아니다")
end)

-- ── 004 パラダイスうちゅう / 042 羅星姫 イクリプス ──

case("P05-004: 덱·트래시의 레벨 3 이하 ＜宇宙＞는 레벨 1로 다룰 수 있다(イクリプス가 레벨 3 ＜宇宙＞를 트래시에 둬도 －10000)", "WXDi-P05-004 FAQ 1", function(t)
  for _, piece in ipairs{true, false} do
    p05(t, {"WXDi-D01-004", "WXDi-D01-001", "WXDi-D01-008"})
    local E = N["042"]
    t:fill(E, 0, "main_deck", 4)
    t:fill(FILL, 0, "ena", 2)
    t:card{cid = 112, power = 12000, level = 3, color = COLOR_RED}
    local o = t:put(112, 1, "signi_center")
    local p = t:put(N["004"], 0, "lrig_deck")
    local h = t:put(E, 0, "hand")
    main(t)
    if piece then
      t:expect(t:answer(t:action(ACT_USE, p)))
      drive(t)
    end
    t:expect(t:answer(t:action(ACT_PLAY, h, "signi_left")))
    drive(t)
    t:expect((t:power(o) == 2000) == piece, piece and "레벨 1로 다뤄 －10000" or "레벨 3이라 아무것도 없다")
  end
end)

-- ── 032 大装 ゲイヴォルグ ──

case("P05-032: 센터 루리그가 「アタックしたとき」를 얻고, 2체면 2개를 얻는다", "WXDi-P05-032 FAQ 1", function(t)
  local center = p05(t)
  t:put(N["032"], 0, "signi_left")
  t:put(N["032"], 0, "signi_right")
  main(t)
  local n = 0
  for _, d in ipairs(t:granted(center)) do if d == N["032"] * 32 then n = n + 1 end end
  t:expect(n == 2, "2개")
end)

-- ── 037 大罠 ハーメルン ──

case("P05-037: 정면 시그니를 뒷면으로 하고, 턴 종료 시 그 존이 비어 있으면 앞면으로 돌린다", "WXDi-P05-037 FAQ 2", function(t)
  p05(t)
  local h = t:put(N["037"], 0, "signi_center")
  local o = t:put(OPP, 1, "signi_center")
  t:card{cid = 113, power = 1000, level = 1, color = COLOR_BLUE}
  t:fill(113, 0, "ena", 2)
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_TARGET) and t:answer(o))
  drive(t, HINT_ATTACK_SIGNI)
  t:expect(not t:face_up(o) and t:count(0, "ena") == 0, "《青》《青》를 내고 뒷면")
  t:answer()
  drive(t, HINT_ENA_CHARGE)
  t:expect(t:is_in(o, 1, "signi_center") and t:face_up(o), "턴 종료 시 앞면")
end)
