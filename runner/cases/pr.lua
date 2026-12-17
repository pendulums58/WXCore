-- 번외(PR) 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local WS, OPP, MID, BIG, LV4, LV0 = 200000, 101000, 101500, 102000, 300100, 300101

local function base(t, opts)
  opts = opts or {}
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(MID, 9000, COLOR_RED, 3)
  t:signi(BIG, 15000, COLOR_RED, 4)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:lrig(LV0, 0, 0, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(opts.opp or LV4, 1, "lrig_center")
  return t:put(opts.center or LV4, 0, "lrig_center")
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function ena(t, n, cid)
  for _ = 1, n do t:put(cid or WS, 0, "ena") end
end

local function pick(t, hint, ...)
  t:expect(t:wait(hint), "힌트 " .. hint)
  t:expect(t:answer(...))
end

local function pay(t, n)
  t:expect(t:wait(HINT_PAY_ENA), "에나 " .. n)
  t:expect(t:answer(table.unpack(t:cards(0, "ena"), 1, n)))
end

local function use(t, c) t:expect(t:answer(t:action(ACT_USE, c))) end

case("ゲームに敗北する: 파워 0 이하로 룰 처리 바니시되면 진다", "PR-422 FAQ 1", function(t)
  base(t)
  local s = t:put(t:no("PR-422"), 0, "signi_left")
  t:single(s, EFFECT_UPDATE_POWER, -8000, 0)
  main(t)
  t:answer(t:action(ACT_END))  -- 다음 룰 처리에서 바니시되고 진다
  t:step()
  t:expect(t:ended() and t:winner() == 1, "패배")
end)

case("デッキがシャッフルされたとき: 리프레시·효과 셔플마다 트리거", "PR-470A FAQ 1", function(t)
  base(t)
  local s = t:put(t:no("PR-470A"), 0, "signi_left")
  local sp = t:put(t:no("PR-318"), 0, "hand")  -- 덱에서 찾고 셔플
  ena(t, 1)
  main(t)
  use(t, sp)
  pay(t, 1)
  t:expect(t:wait(HINT_SELECT))
  t:expect(t:answer())
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(s) == 10000, "5000 + 5000")
end)

case("ストール・ストーリー: 상대 루리그 트래시의 아츠를 색을 무시하고 쓴다", "PR-433 FAQ 4", function(t)
  base(t)
  local arts = t:put(t:no("PR-433"), 0, "lrig_deck")
  local other = t:put(t:no("PR-474"), 1, "lrig_trash")  -- 《白》×0 아츠
  local x = t:put(BIG, 1, "signi_left")
  t:put(t:no("PR-467"), 0, "ena")  -- 녹색 카드로
  main(t)
  use(t, arts)
  pick(t, HINT_TARGET, other)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:action(ACT_USE, other) ~= nil, "이 턴 동안 내 루리그 덱에 있는 것처럼")
end)

case("カウンター・ヴァンプ: 이 턴에 상대 효과로 떠난 시그니가 없으면 ①은 아무 일도 없다", "PR-463 FAQ 1", function(t)
  base(t)
  local arts = t:put(t:no("PR-463"), 0, "lrig_deck")
  local x = t:put(BIG, 1, "signi_left")
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_DEFENSE))
  use(t, arts)
  pick(t, HINT_MODE, 0)
  pick(t, HINT_TARGET, x)
  t:expect(t:wait(HINT_DEFENSE) or t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:is_in(x, 1, "signi_left"))
end)

case("星占の巫女　リメンバ・ナイト: 상대 루리그의 【起】 코스트가 《無》 하나 늘어난다", "PR-046 FAQ 2", function(t)
  base(t, {opp = t:no("PR-046")})
  local lc = t:cards(0, "lrig_center")[1]
  t:script(LV4, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_LRIG)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end]])
  main(t)
  t:expect(t:action(ACT_ABILITY, lc) == nil, "엔이 없으면 쓸 수 없다")
end)

case("五体合体　グレートタマヨリオー: 레벨 0에서 ＜タマ＞ 5장을 제외하고 그로우", "PR-469", function(t)
  base(t, {center = LV0})
  local g = t:put(t:no("PR-469"), 0, "lrig_deck")
  local ls = {}
  for i = 1, 5 do ls[i] = t:put(LV4, 0, "lrig_deck") end
  t:begin(0, PHASE_GROW)
  pick(t, HINT_GROW, g)
  t:expect(t:wait(HINT_SELECT))
  t:expect(t:answer(table.unpack(ls)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(g, 0, "lrig_center") and t:is_in(ls[1], 0, "exclude"), tostring(t:is_in(g, 0, "lrig_center")) .. " " .. tostring(t:is_in(ls[1], 0, "exclude")) .. " ex " .. t:count(0, "exclude") .. " ld " .. t:count(0, "lrig_deck") .. " lt " .. t:count(0, "lrig_trash"))
end)


case("五体合体　グレートタマヨリオー: ビカム・ユー①·クロス・テンスグロウ！로도 레벨 0(흰·검은 タマ)에서 그로우", "PR-469, WXK02-029, PR-476 FAQ 1, 테스터 보고 2026-12-16", function(t)
  for _, v in ipairs{{5, "WXK02-029", 5}, {837, "WXK02-029", 5}, {837, "WXK02-029", 4}, {837, "PR-476", 5}} do
    local center, arts, n = v[1], t:no(v[2]), v[3]
    local tag = center .. " " .. v[2] .. " ×" .. n
    base(t, {center = center})
    local g = t:put(t:no("PR-469"), 0, "lrig_deck")
    for _ = 1, n do t:put(LV4, 0, "lrig_deck") end
    local a = t:put(arts, 0, "lrig_deck")
    local stop = v[2] == "PR-476" and HINT_PRE_ATTACK or HINT_MAIN
    t:begin(0, v[2] == "PR-476" and PHASE_ATTACK or PHASE_MAIN)
    t:expect(t:wait(stop), tag)
    use(t, a)
    t:step()
    for _ = 1, 10 do
      local r = t:request()
      if not r or r.hint == stop then break end
      if r.hint == HINT_SCRIPT then t:answer(v[2] == "PR-476" and 1 or 0)  -- 그로우한다(예) / 모드 ①
      else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
      t:step()
    end
    t:expect(t:is_in(g, 0, "lrig_center") == (n == 5), tag .. " 그로우")
    t:expect(t:count(0, "exclude") == (n == 5 and 5 or 0), tag .. " 제외 " .. t:count(0, "exclude"))
  end
end)

case("起源の創鍵 ウィクロス: 대미지를 받는 대신 키를 루리그 트래시에 둘 수 있다", "PR-K085", function(t)
  for _, yes in ipairs{1, 0} do
    base(t)
    local k = t:put(t:no("PR-K085"), 0, "key")
    local a = t:put(BIG, 1, "signi_left")
    t:begin(1, PHASE_ATTACK)
    pick(t, HINT_ATTACK_SIGNI, a)
    pick(t, HINT_SCRIPT, yes)
    t:expect(t:wait(HINT_ATTACK_SIGNI) or t:wait(HINT_ATTACK_LRIG))
    t:expect(t:is_in(k, 0, yes == 1 and "lrig_trash" or "key") and t:count(0, "life_cloth") == (yes == 1 and 5 or 4))
  end
end)

case("起源の創鍵 ウィクロス: 상대 시그니 존 하나를 없애고 다음 상대 턴 끝에 되살린다", "PR-K085", function(t)
  base(t)
  local k = t:put(t:no("PR-K085"), 0, "key")
  local x = t:put(MID, 1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, k, 1)))
  t:expect(t:wait(HINT_ZONE))
  local z = t:request().options[1]
  t:expect(t:answer(z))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(x, 1, "trash") and t:count(0, "life_cloth") == 4, "그 존의 시그니는 트래시")
  -- 다음 상대 턴: 지운 존에는 낼 수 없다. 그 턴의 어택 페이즈 종료 시 되살아나 그다음 상대 턴에는 낼 수 있다
  local h = t:put(OPP, 1, "hand")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_MAIN) and t:turn_player() == 1)
  t:expect(t:action(ACT_PLAY, h, "signi_left") == nil, "다음 상대 턴에는 지워져 있다")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_MAIN) and t:turn_player() == 0)
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_MAIN) and t:turn_player() == 1)
  t:expect(t:action(ACT_PLAY, h, "signi_left") ~= nil, "되살아났다")
end)

case("虚鍵の閻魔　ウリス: 에나의 색이 3종류 이상일 때만 낼 수 있다", "PR-K060", function(t)
  for _, n in ipairs{3, 2} do
    base(t)
    t:add_coin(0, 1)
    local k = t:put(t:no("PR-K060"), 0, "lrig_deck")
    t:signi(201001, 1000, COLOR_RED, 1)
    t:signi(201002, 1000, COLOR_BLUE, 1)
    t:put(WS, 0, "ena")
    t:put(201001, 0, "ena")
    if n == 3 then t:put(201002, 0, "ena") end
    main(t)
    t:expect((t:action(ACT_KEY, k) ~= nil) == (n == 3))
  end
end)

case("Ｓｔｉｒｒｅｄ　Ｈｅｒｏｉｎｅｓ: 제외한 시그니의 큰 레벨·파워를 레조네이터가 얻는다", "PR-K065A·B", function(t)
  base(t)
  t:card{cid = 201010, power = 5000, level = 2, classes = {"精像：天使"}, color = COLOR_WHITE}
  t:card{cid = 201011, power = 8000, level = 3, classes = {"精像：天使"}, color = COLOR_WHITE}
  local k = t:put(t:no("PR-K065A"), 0, "key")
  local r = t:put(t:no("PR-K065B"), 0, "lrig_trash")
  local a, b = t:put(201010, 0, "trash"), t:put(201011, 0, "trash")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, k)))
  pick(t, HINT_SELECT, a, b)
  t:expect(t:wait(HINT_ZONE))
  t:expect(t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_MAIN))
  local on = t:cards(0, "signi_left")[1] or t:cards(0, "signi_center")[1] or t:cards(0, "signi_right")[1]
  t:expect(on ~= nil and t:cid(on) == t:no("PR-K065B") and t:power(on) == 8000 and t:level(on) == 3)
  t:expect(t:is_in(k, 0, "lrig_trash") and t:count(0, "exclude") == 2)
end)

case("祝福の五光: ②를 고르면 5장 뽑고 상대가 2장 고른다(코스트 감소와 모드 선택이 같이 돈다)", "PR-K068 FAQ 3", function(t)
  base(t)
  local sp = t:put(t:no("PR-K068"), 0, "hand")
  t:signi(201003, 1000, COLOR_RED, 1)
  t:put(201003, 0, "ena")
  t:add_coin(1, 2)  -- 《赤×2》 줄어 《無×1》만
  t:put(MID, 1, "signi_left")
  main(t)
  use(t, sp)
  pick(t, HINT_MODE, 1)
  pay(t, 1)
  t:expect(t:wait(HINT_SELECT) and t:request().player == 1, "상대가 고른다")
  t:expect(t:count(0, "hand") == 5)
  t:expect(t:answer(table.unpack(t:request().options, 1, 2)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:count(0, "hand") == 3 and t:count(1, "signi_left") == 1, "①은 안 했다")
end)

-- 다음 플레이어 0의 그로우 요청까지 진행한다(행동 창은 끝내기, 그 밖에는 첫 선택지·안 고름)
local function until_my_grow(t)
  t:step()
  for _ = 1, 200 do
    local r = t:request()
    if not r then return nil end
    if r.player == 0 and r.hint == HINT_GROW then return r end
    local stop = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE or r.hint == HINT_CUTIN) and t:action(ACT_END)
    if stop then t:expect(t:answer(stop))
    elseif r.min == 0 then t:expect(t:answer())
    else t:expect(t:answer(table.unpack(r.options, 1, r.min))) end
    t:step()
  end
end

local function become_base(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  t:card{cid = 300210, type = TYPE_LRIG, level = 3, limit = 8, color = COLOR_WHITE, lrig_types = {"タマ"}}
  t:card{cid = 300211, type = TYPE_LRIG, level = 5, limit = 12, color = COLOR_WHITE, lrig_types = {"タマ"}, grow = "{W}{W}{W}{W}{W}"}
  t:card{cid = 300212, type = TYPE_LRIG, level = 5, limit = 12, color = COLOR_WHITE, lrig_types = {"タマ", "イオナ"}, grow = "{W}"}
  local lc = t:put(300210, 0, "lrig_center")
  local five = t:put(300211, 0, "lrig_deck")
  local mixed = t:put(300212, 0, "lrig_deck")
  local a = t:put(t:no("PR-477"), 0, "lrig_deck")
  return lc, five, mixed, a
end

case("ビカム・ユアセルフ: ②③ — 다음 그로우 페이즈에 같은 루리그 타입의 레벨 5로 코스트 없이 그로우", "PR-477 FAQ 1·2", function(t)
  local lc, five, mixed, a = become_base(t)
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)), "사용")
  t:expect(t:wait(HINT_MODE) and t:answer(1, 2), "②③")
  local r = until_my_grow(t)
  t:expect(r ~= nil, "다음 내 그로우 페이즈")
  if not r then return end
  local has = {}
  for _, o in ipairs(r.options) do has[o] = true end
  t:expect(has[five], "레벨을 무시하고 ＜タマ＞ 레벨 5로(에나 없이)")
  t:expect(not has[mixed], "＜タマ/イオナ＞는 완전히 같지 않다(FAQ 1)")
  t:expect(t:answer(five))
  t:step()
  t:expect(t:is_in(five, 0, "lrig_center"), "그로우함")
end)

case("ビカム・ユアセルフ: ① — 이 카드를 센터 루리그 아래에 둔다", "PR-477", function(t)
  local lc, five, mixed, a = become_base(t)
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)), "사용")
  t:expect(t:wait(HINT_MODE) and t:answer(0), "①")
  t:expect(t:wait(HINT_MAIN))
  local under = t:under(lc)
  local found = false
  for _, c in ipairs(under) do if t:cid(c) == t:no("PR-477") then found = true end end
  local where = ""
  local cid = t:no("PR-477")
  for _, z in ipairs{"lrig_deck", "lrig_trash", "check", "exclude", "trash", "lrig_center", "hand"} do
    for _, c in ipairs(t:cards(0, z)) do if t:cid(c) == cid then where = where .. z .. " " end end
  end
  t:expect(found, "센터 루리그 아래(아래 " .. #under .. ", 카드 위치 " .. where .. ", 센터 " .. tostring(t:is_in(lc, 0, "lrig_center")) .. ")")
end)

case("ビカム・ユアセルフ: 실제 카드 — タウィル＝トレ(Lv3)에서 タウィル＝フェム(Lv5)로", "PR-477 FAQ 2", function(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  t:put(2135, 0, "lrig_center")               -- 永らえし者 タウィル＝トレ
  local five = t:put(301, 0, "lrig_deck")     -- 永らえし者 タウィル＝フェム(그로우 《白×3》)
  local a = t:put(t:no("PR-477"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)), "사용")
  t:expect(t:wait(HINT_MODE) and t:answer(1, 2), "②③")
  local r = until_my_grow(t)
  t:expect(r ~= nil, "다음 내 그로우 페이즈")
  if not r then return end
  local has = false
  for _, o in ipairs(r.options) do if o == five then has = true end end
  t:expect(has, "에나 없이 레벨 5로 그로우할 수 있다")
end)

case("ビカム・ユアセルフ: 상대 턴에 쓰면 바로 다음 내 그로우 페이즈(①③, ハナレ 레벨 3 → 5)", "PR-477 FAQ 2, 사용자 보고 2026-12-03", function(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  local lc = t:put(2600, 0, "lrig_center")   -- 懇願の冥者 ハナレ(레벨 3)
  local five = t:put(3238, 0, "lrig_deck")   -- 真幸の冥者 ハナレ(레벨 5, 그로우 《黒×2》)
  local a = t:put(t:no("PR-477"), 0, "lrig_deck")
  for _ = 1, 4 do t:put(444, 0, "ena") end   -- 검정
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_DEFENSE), "상대 어택 페이즈의 내 방어 창")
  t:expect(t:answer(t:action(ACT_USE, a)), "상대 턴에 사용")
  t:expect(t:wait(HINT_MODE) and t:answer(0, 2), "①③")
  local r = until_my_grow(t)
  t:expect(r ~= nil, "다음 내 그로우 페이즈")
  if not r then return end
  local has = false
  for _, o in ipairs(r.options) do if o == five then has = true end end
  t:expect(has, "레벨을 무시하고 레벨 5 후보")
  t:expect(#t:under(lc) == 1, "①: 이 카드를 센터 루리그 아래에")
end)

case("クロス・テンスグロウ！: 그로우 코스트를 낼 수 없으면 그로우하지 않고 뒷부분만(지불 요청 없음)", "PR-476 FAQ 1, AI 덱 랜덤 대전(후보 없는 에나 지불 요청)", function(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:card{cid = 300220, type = TYPE_LRIG, level = 2, limit = 5, color = COLOR_WHITE, lrig_types = {"タマ"}}
  t:card{cid = 300221, type = TYPE_LRIG, level = 3, limit = 8, color = COLOR_WHITE, lrig_types = {"タマ"}, grow = "{W}{W}"}
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  local lc = t:put(300220, 0, "lrig_center")
  local three = t:put(300221, 0, "lrig_deck")
  local a = t:put(t:no("PR-476"), 0, "lrig_deck")
  t:begin(0, PHASE_ATTACK)  -- 사용 타이밍: 어택 페이즈
  t:expect(t:wait(HINT_PRE_ATTACK))
  t:expect(t:answer(t:action(ACT_USE, a)), "사용(에나 없음)")
  t:step()
  local asked_pay = false
  for _ = 1, 10 do
    local r = t:request()
    if not r or r.hint == HINT_PRE_ATTACK or r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then break end
    if r.hint == HINT_PAY_ENA then asked_pay = true break end
    if r.type == 0 then t:answer(1) elseif r.min == 0 then t:answer() else t:answer(table.unpack(r.options, 1, r.min)) end
    t:step()
  end
  t:expect(not asked_pay, "낼 수 없는 그로우 코스트를 묻지 않는다")
  t:expect(t:is_in(lc, 0, "lrig_center") and t:is_in(three, 0, "lrig_deck"), "그로우하지 않음")
end)

case("§アメンボ§: 《青》か《黒》는 에나를 고를 때 어느 색으로든 낸다(물음은 한 번)", "PR-373 【自】「《青》か《黒》を支払ってもよい」", function(t)
  local BLUE, BLACK, SP = 203100, 205100, 300222
  for _, want in ipairs{BLUE, BLACK, WS} do
    base(t)
    t:signi(BLUE, 1000, COLOR_BLUE, 1)
    t:signi(BLACK, 1000, COLOR_BLACK, 1)
    t:card{cid = SP, type = TYPE_SPELL, color = COLOR_WHITE}
    t:script(SP, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_HAND,0,nil),REASON_EFFECT+REASON_DISCARD)
  end)
  c:RegisterEffect(e1)
end]])
    t:put(t:no("PR-373"), 0, "hand")
    local sp = t:put(SP, 0, "hand")
    local o = t:put(BIG, 1, "signi_left")
    local e = {[BLUE] = t:put(BLUE, 0, "ena"), [BLACK] = t:put(BLACK, 0, "ena"), [WS] = t:put(WS, 0, "ena")}
    main(t)
    use(t, sp)
    pick(t, HINT_TARGET, o)
    pick(t, HINT_SCRIPT, 1)
    t:expect(t:wait(HINT_PAY_ENA), "물음 한 번 뒤 바로 에나")
    if want == WS then
      t:expect(not t:answer(e[WS]), "백색으로는 못 낸다")
    else
      t:expect(t:answer(e[want]), "색 " .. want)
      t:expect(t:wait(HINT_MAIN) and t:is_in(e[want], 0, "trash") and t:power(o) == 10000, "－5000")
    end
  end
end)
