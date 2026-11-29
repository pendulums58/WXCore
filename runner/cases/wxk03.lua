-- WXK03 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local WS, OPP, MID, LV4, LV0 = 200000, 101000, 101500, 300100, 300101
local GREEN, BLACK, BLUE = 202000, 202003, 202002

local function base(t, opts)
  opts = opts or {}
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(MID, 9000, COLOR_RED, 3)
  t:signi(GREEN, 1000, COLOR_GREEN, 1)
  t:signi(BLACK, 1000, COLOR_BLACK, 1)
  t:signi(BLUE, 1000, COLOR_BLUE, 1)
  t:lrig(LV4, 4, 11, opts.types or {"タマ"}, opts.color or COLOR_WHITE)
  t:lrig(LV0, 0, 0, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  if opts.setup then opts.setup() end
  t:put(opts.opp or LV4, 1, "lrig_center")
  return t:put(opts.center or LV4, 0, "lrig_center")
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function use(t, c) t:expect(t:answer(t:action(ACT_USE, c))) end

-- 그 힌트가 올 때까지 다른 요청은 첫 선택지로(메인·어택 창은 넘긴다)
local function until_hint(t, ...)
  local want = {...}
  t:step()
  for _ = 1, 80 do
    local r = t:request()
    if not r then return false end
    for _, h in ipairs(want) do if r.hint == h then return true end end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:expect(t:answer(pass)) else t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))) end
    t:step()
  end
  return false
end

case("カーニバル　†ＭＡＩＳ†: 선언한 이름의 상대 시그니는 뒤에 나와도 서번트 ZERO가 된다", "WXK03-002 FAQ 2", function(t)
  local lc = base(t, {types = {"カーニバル"}, color = COLOR_BLACK})
  local m = t:put(t:no("WXK03-002"), 0, "lrig_deck")
  local x = t:put(MID, 1, "signi_left")
  t:put(MID, 0, "trash")  -- 선언 후보는 내 카드에서
  t:add_coin(0, 1)
  t:begin(0, PHASE_GROW)
  t:expect(t:wait(HINT_GROW))
  t:expect(t:answer(m))
  t:expect(until_hint(t, HINT_ANNOUNCE))
  t:expect(t:answer(MID))
  t:step()
  t:expect(t:request().hint ~= HINT_ANNOUNCE, "응답 " .. t:request().hint)
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:power(x) == 1000 and t:level(x) == 1, "장에 있던 것 " .. t:power(x))
  t:put(MID, 1, "signi_center")
  local z = t:cards(1, "signi_center")[1]
  t:expect(t:power(z) == 1000, "뒤에 나온 것도 " .. t:power(z))
end)

case("カーニバル　†ＭＡＩＳ†: 상대 에나의 【マルチエナ】를 잃는다", "WXK03-002", function(t)
  base(t, {center = t:no("WXK03-002")})
  local s = t:put(t:no("WXK01-119"), 1, "ena")
  t:expect(not t:keyword(s, EFFECT_MULTI_ENA), "잃는다")
  local mine = t:put(t:no("WXK01-119"), 0, "ena")
  t:expect(t:keyword(mine, EFFECT_MULTI_ENA), "내 것은 그대로")
end)

case("極装　EXカリバン: 레벨이 다른 빨강 시그니 2체 위에만 낸다(같은 레벨 2체면 못 낸다)", "WXK03-021, 용어집: ライズ", function(t)
  for _, differ in ipairs{false, true} do
    base(t, {types = {"リル"}, color = COLOR_RED})
    local ex = t:put(t:no("WXK03-021"), 0, "hand")
    t:put(OPP, 0, "signi_left")
    t:put(differ and MID or OPP, 0, "signi_center")
    main(t)
    local act = t:action(ACT_PLAY, ex, "signi_left")
    t:expect((act ~= nil) == differ, differ and "1·3이면 낸다" or "1·1이면 못 낸다")
    if differ then
      t:expect(t:answer(act))
      t:expect(t:wait(HINT_SELECT) and t:answer(t:request().options[1]))
      t:expect(t:wait(HINT_MAIN) and #t:under(ex) == 2)
    end
  end
end)

-- ── 夢限 -Ｐ-/-Ｅ-: 양면 카드, 키 여러 장 ──

-- 지금 메인 페이즈를 끝내고 다음 내 메인 페이즈까지(상대 턴은 넘긴다)
local function next_my_main(t)
  t:expect(t:answer(t:action(ACT_END)))
  local opp_seen = false
  for _ = 1, 400 do
    t:step()
    local r = t:request()
    if not r then return false end
    opp_seen = opp_seen or t:turn_player() == 1
    if r.hint == HINT_MAIN and r.player == 0 and opp_seen then return true end
    local pass = t:action(ACT_END)
    if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  return false
end

case("夢限　-Ｐ-: 키를 여러 장 내고, 【起】 5번째에 -Ｅ-로 뒤집힌다(앞면 효과는 안 이어받고 아츠를 아래에)", "WXK03-003A FAQ 1·4, WXK03-003B FAQ 2, rule_240419", function(t)
  local p = base(t, {center = 6379})
  local k1, k2 = t:put(6384, 0, "lrig_deck"), t:put(6393, 0, "lrig_deck")  -- リメンバ·ハナレ 키(코인 1)
  local arts = t:put(6381, 0, "lrig_trash")
  t:add_coin(0, 2)
  for _ = 1, 8 do t:put(WS, 0, "ena") end
  main(t)
  for _, k in ipairs{k1, k2} do
    t:expect(t:answer(t:action(ACT_KEY, k)))
    t:expect(until_hint(t, HINT_MAIN))
  end
  t:expect(#t:cards(0, "key") == 2, "키 2장이 함께 장에")
  for n = 1, 5 do
    t:expect(t:cid(p) == 6379, "아직 -Ｐ- " .. n)
    t:expect(t:answer(t:action(ACT_ABILITY, p, 0)), "【起】 " .. n)
    t:expect(until_hint(t, HINT_MAIN))
    if n == 1 then t:expect(t:level(p) == 4, "상대 센터와 같은 레벨") end
    if n < 5 then t:expect(next_my_main(t), "다음 내 턴 " .. n) end
  end
  t:expect(t:cid(p) == 6380 and t:is_in(p, 0, "lrig_center"), "같은 카드가 -Ｅ-로")
  t:expect(t:level(p) == 5, "레벨은 -Ｅ-에 적힌 5(-Ｐ-가 받던 효과는 없다) " .. t:level(p))
  local u = t:under(p)
  t:expect(u[#u] == arts and t:is_in(arts, 0, "lrig_center") == false, "루리그 트래시의 아츠를 아래에")
  t:expect(#t:cards(0, "key") == 2, "-Ｅ-도 키 여러 장")
end)

case("夢限　-Ｐ-: 능력을 잃으면 룰 처리로 키 1장만 남기고 루리그 트래시에", "WXK03-003A FAQ 5", function(t)
  local p = base(t, {center = 6379})
  local k1, k2 = t:put(6384, 0, "key"), t:put(6393, 0, "key")
  t:single(p, EFFECT_LOSE_ABILITY, 0, 0)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_RULE_TRASH), "남기지 않을 키를 고른다")
  t:expect(t:answer(k1))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(k1, 0, "lrig_trash") and t:is_in(k2, 0, "key"))
end)

case("夢限　-Ｐ-: 【起】는 상대 센터 루리그를 대상으로, 그 값을 「基本」 레벨로 한다(다른 수정은 그 위에)", "WXK03-003A 텍스트, FAQ 4", function(t)
  local p = base(t, {center = 6379})
  for _ = 1, 2 do t:put(WS, 0, "ena") end
  t:single(p, EFFECT_UPDATE_LEVEL, 1, 0)  -- 레벨 +1이 먼저 걸려 있다
  main(t)
  t:expect(t:level(p) == 2, "1 + 1")
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)))
  t:expect(until_hint(t, HINT_TARGET), "상대 센터 루리그를 대상으로")
  t:expect(t:answer(t:center(1)))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:level(p) == 5, "기본 레벨이 상대 센터(4)가 되고 +1은 그대로 " .. t:level(p))
end)

case("神聖なる美将　ジャンヌ: 장의 레벨 3 이하 빨강 1체 + 트래시의 레벨이 서로 다른 빨강 3장을 겹쳐 낸다", "WXEX1-35 FAQ 2·3", function(t)
  for _, ok in ipairs{true, false} do
    base(t, {types = {"リル"}, color = COLOR_RED})
    t:signi(203001, 1000, COLOR_RED, 1)
    t:signi(203002, 1000, COLOR_RED, 2)
    t:signi(203003, 1000, COLOR_RED, 3)
    local j = t:put(t:no("WXEX1-35"), 0, "hand")
    local f = t:put(203003, 0, "signi_left")  -- 장의 레벨 3(트래시에도 레벨 3이 있어도 된다. FAQ 3)
    local tr = {t:put(203001, 0, "trash"), t:put(203003, 0, "trash"), t:put(ok and 203002 or 203001, 0, "trash")}
    main(t)
    local act = t:action(ACT_PLAY, j, "signi_left")
    t:expect((act ~= nil) == ok, ok and "1·3·2면 낸다" or "1·3·1이면 못 낸다")
    if ok then
      t:expect(t:answer(act))
      t:expect(t:wait(HINT_SELECT) and t:request().source == j)
      t:expect(t:answer(table.unpack(tr)))
      t:expect(t:wait(HINT_MAIN))
      t:expect(t:is_in(j, 0, "signi_left") and #t:under(j) == 4 and t:count(0, "trash") == 0, "4장 모두 아래에")
    end
  end
end)
