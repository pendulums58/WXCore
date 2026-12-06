-- WXDi-P15 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

local function p15(t, center)
  t:start{db = true, seed = 1}
  for i = 1, 98 do N[("%03d"):format(i)] = t:no(("WXDi-P15-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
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

-- ── 055 大罠　あや//THE DOOR ──

case("P15-055: 코인을 낸 【起】의 처리 뒤에 「《コインアイコン》を１枚以上支払ったとき」가 발동한다", "WXDi-P15-055 FAQ 1", function(t)
  p15(t)
  local a = t:put(N["055"], 0, "signi_left")
  local x = t:put(N["068"], 0, "trash")  -- ＜闘争派＞ 시그니
  t:add_coin(0, 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, a, 0)), "《コインアイコン》 1장으로 덱 3장 트래시")
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:coins(0) == 0)
  t:expect(t:is_in(x, 0, "signi_center") or t:is_in(x, 0, "signi_right"), "트래시의 ＜闘争派＞ 시그니를 장에")
end)

-- ── 008 闘争者カーニバル　#T# ──

case("P15-008: 코인 5장을 얻고, 이 게임 동안 코인은 스펠과 시그니에만 낼 수 있다", "WXDi-P15-008 FAQ 1", function(t)
  local mc = p15(t, t:no("WXDi-P15-008"))
  t:lrig(909901, 1, 0, {"タマ"}, COLOR_WHITE)
  t:script(909901, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_ASSIST)
  e1:SetCoinCost(1)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end]])
  local l = t:put(909901, 0, "lrig_assist_left")
  local a = t:put(N["055"], 0, "signi_left")
  t:add_coin(0, 2)
  main(t, 0)
  t:expect(t:action(ACT_ABILITY, l, 0) ~= nil, "제한 전에는 루리그의 코인 【起】를 쓸 수 있다")
  t:expect(t:answer(t:action(ACT_ABILITY, mc, 0)), "에나가 없어 《ゲーム１回》만 쓸 수 있다")
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:coins(0) == 5, "5장(상한) " .. t:coins(0))
  t:expect(t:action(ACT_ABILITY, l, 0) == nil, "루리그에는 코인을 낼 수 없다")
  t:expect(t:action(ACT_ABILITY, a, 0) ~= nil, "시그니에는 낼 수 있다")
end)

-- ── 041 アルフォウソーンアイビー ──

-- p0이 자기에게 데미지를 주는 시험용 시그니
local function self_damage(t)
  t:card{cid = 909902, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909902, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) Duel.Damage(tp) end)
  c:RegisterEffect(e1)
end]])
  return t:put(909902, 0, "signi_right")
end

local function ivy(t, deck)
  p15(t)
  t:put(N["037"], 0, "lrig_assist_left")
  local g = t:put(N["041"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  local h = self_damage(t)
  main(t, 0)
  for _, x in ipairs(t:cards(0, "main_deck")) do
    if #t:cards(0, "main_deck") <= deck then break end
    t:move(x, 0, "trash")
  end
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN))
  return h
end

case("P15-041: 다음 데미지 대신 덱 위 3장을 트래시에(라이프는 그대로)", "WXDi-P15-041 FAQ 1", function(t)
  ivy(t, 10)
  t:expect(t:count(0, "life_cloth") == 5, "데미지를 받지 않았다 " .. t:count(0, "life_cloth"))
  t:expect(t:count(0, "main_deck") == 7, "덱 3장 " .. t:count(0, "main_deck"))
end)

case("P15-041: 덱이 2장 이하면 대신하지 못하고, 걸린 것은 모두 그 데미지로 끝난다", "WXDi-P15-041 FAQ 2", function(t)
  local h = ivy(t, 2)
  t:expect(t:count(0, "life_cloth") == 4, "데미지를 받았다 " .. t:count(0, "life_cloth"))
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:count(0, "life_cloth") <= 3, "다음 데미지는 대신하지 않는다 " .. t:count(0, "life_cloth"))
end)

-- ── 065 幻獣　緑子//THE DOOR ──

case("P15-065: 아래에 있으면 위의 ＜解放派＞ 시그니가 「アタックフェイズ開始時、カードを１枚引く」를 얻는다", "WXDi-P15-065 FAQ 1", function(t)
  p15(t)
  local host = t:put(N["061"], 0, "signi_left")  -- 羅星　サシェ//THE DOOR(＜解放派＞)
  t:put_under(t:put(N["065"], 0, "trash"), host)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local n = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_END)))
  drive(t, HINT_ATTACK_SIGNI)
  t:expect(t:count(0, "hand") == n + 1, "1장 뽑았다 " .. t:count(0, "hand") - n)
end)

-- ── 081 羅石　レイ//THE DOOR ──

case("P15-081: 같은 시그니 존에 【ゲート】가 있는 동안만 「アタックフェイズ開始時、カードを１枚引く」를 얻는다", "WXDi-P15-081, WXDi-P15-081 FAQ 1", function(t)
  p15(t)
  t:put(N["081"], 0, "signi_left")
  t:put(N["081"], 0, "signi_right")
  t:place_gate(0, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local n = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_END)))
  drive(t, HINT_ATTACK_SIGNI)
  t:expect(t:count(0, "hand") == n + 1, "【ゲート】 있는 쪽만 1장 " .. t:count(0, "hand") - n)
end)
