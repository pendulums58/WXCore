-- WXK04 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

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

case("ゼラチン・ボディ: 베트하면 이 턴 다음 대미지 2번을 막는다", "WXK04-019", function(t)
  base(t, {types = {"エルドラ"}, color = COLOR_BLUE})
  local a = t:put(t:no("WXK04-019"), 0, "lrig_deck")
  t:put(BLUE, 0, "ena")
  t:add_coin(0, 2)
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_DEFENSE))
  use(t, a)
  t:expect(until_hint(t, HINT_BET))
  t:expect(t:answer(1))
  t:expect(until_hint(t, HINT_ATTACK_LRIG))
  t:expect(t:answer(t:center(1)))
  t:expect(until_hint(t, HINT_MAIN, HINT_GROW, HINT_ENA_CHARGE, HINT_ATTACK_LRIG) or true)
  t:expect(t:count(0, "life_cloth") == 5, "막았다 " .. t:count(0, "life_cloth"))
end)

case("カーニバル　－Ｋ－: 덱에서 「レベル４として扱ってもよい」 시그니도 레벨 4로 찾는다", "WXK04-005, WX18-067", function(t)
  base(t)
  local k = t:put(t:no("WXK04-005"), 0, "lrig_deck")
  local any = t:put(t:no("WX18-067"), 0, "main_deck")  -- 羅星　≡コニプラ≡(레벨 1)
  t:add_coin(0, 2)
  main(t)
  t:expect(t:answer(t:action(ACT_KEY, k)))
  t:expect(until_hint(t, HINT_SELECT))
  local o = t:request().options
  t:expect(#o == 1 and o[1] == any, "≡コニプラ≡만")
end)

case("カーニバル　－Ｋ－: 센터 루리그가 얻은 엑시드 1로 내 시그니가 트래시의 시그니와 같은 카드가 된다", "WXK04-005 FAQ 4", function(t)
  local center = base(t)
  local k = t:put(t:no("WXK04-005"), 0, "key")
  local u = t:put(LV0, 0, "lrig_trash")
  t:put_under(u, center)
  local mine = t:put(WS, 0, "signi_center")
  local src = t:put(MID, 0, "trash")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK))
  t:expect(t:answer(t:action(ACT_ABILITY, center)), "엑시드 능력을 쓴다")
  t:expect(until_hint(t, HINT_PRE_ATTACK, HINT_ATTACK_SIGNI))
  t:expect(t:power(mine) == 9000 and t:level(mine) == 3, "같은 카드 " .. t:power(mine) .. " " .. t:level(mine))
  t:expect(t:is_in(u, 0, "lrig_trash"))
end)
