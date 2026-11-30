-- WXDi-D02 DIVA DEBUT DECK にじさんじ ver.さんばか 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local N = {}  -- "04" → cid
local NOS = {"01LAT", "02L", "03L", "04L", "05LAT", "06LT", "07LT", "08LAT", "09LA", "10LA", "11A", "12A", "13A",
             "14T", "15T", "16T", "17AT", "18AT", "19LAT", "20", "21", "22", "23", "24", "25", "26", "27", "28", "29"}
local VIRT, FILL, OPP = 100, 101, 102

-- 실제 DB 대전. lrigs: 장에 둘 루리그 번호(센터, 왼쪽 어시스트, 오른쪽 어시스트)
local function d02(t, lrigs, opts)
  opts = opts or {}
  t:start{db = true, seed = 1}
  for _, no in ipairs(NOS) do N[no:sub(1, 2)] = t:no("WXDi-D02-" .. no) end
  t:card{cid = VIRT, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏械：バーチャル"}}
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏羅：宇宙"}}
  t:signi(OPP, 3000, COLOR_RED, 1)
  if not opts.no_deck then t:fill(FILL, 0, "main_deck", 10) end
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(N["04"], 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs) do out[i] = t:put(N[no], 0, zones[i]) end
  return table.unpack(out)
end

local function main(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function pick(t, hint, ...)
  t:expect(t:wait(hint), "힌트 " .. hint)
  t:expect(t:answer(...))
end

local function grow_assist(t, c, zone) t:expect(t:answer(t:action(ACT_GROW, c, zone))) end

-- ── 04 リゼ ──

case("D02-04: 【チーム起】 ＜さんばか＞ 3체면 ＜バーチャル＞ +2000, 다음 상대 턴 끝까지", "WXDi-D02-04L FAQ 1", function(t)
  local rize = d02(t, {"04", "05", "08"})
  local v = t:put(VIRT, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, rize)))
  pick(t, HINT_TARGET, v)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(v) == 3000)
  t:expect(t:action(ACT_ABILITY, rize) == nil, "《ターン１回》")
end)

case("D02-04: 팀이 아니면 【チーム起】를 쓸 수 없다", "WXDi-D02-04L FAQ 1", function(t)
  local rize = d02(t, {"04"})
  t:put(VIRT, 0, "signi_left")
  main(t)
  t:expect(t:action(ACT_ABILITY, rize) == nil)
end)

case("D02-04: 【出】 덱 2장이면 2장을 보고, 하나도 아래로 돌리지 않으면 처리 뒤 리프레시", "WXDi-D02-04L FAQ 2", function(t)
  d02(t, {"03"}, {no_deck = true})
  local a, b = t:put(VIRT, 0, "main_deck"), t:put(VIRT, 0, "main_deck")
  t:put(FILL, 0, "trash")
  local g = t:put(N["04"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  t:begin(0, PHASE_GROW)
  pick(t, HINT_GROW, g)
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_SELECT, a, b)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(a, 0, "hand") and t:is_in(b, 0, "hand"))
  t:expect(t:refreshes(0) == 1, "덱 0장 → 처리 뒤 리프레시")
end)

-- ── 07 アンジュ (어시스트 Lv2) ──

case("D02-07: 상대 시그니가 1체뿐이면 둘 다 그것을 고르고 트래시로 간다", "WXDi-D02-07LT FAQ 1", function(t)
  d02(t, {"04", "06", "08"})
  local g = t:put(N["07"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  local o = t:put(OPP, 1, "signi_center")
  main(t)
  grow_assist(t, g, "lrig_assist_left")
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_TARGET, o)
  pick(t, HINT_TARGET, o)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(o, 1, "trash"))
end)

-- ── 09 とこ (어시스트 Lv1) ──

case("D02-09: 3장을 트래시에 둔 뒤 그 중의 ＜バーチャル＞도 대상으로 한다", "WXDi-D02-09LA FAQ 1", function(t)
  d02(t, {"04", "05", "08"}, {no_deck = true})
  t:fill(FILL, 0, "main_deck", 5)
  local v = t:put(VIRT, 0, "main_deck")
  local g = t:put(N["09"], 0, "lrig_deck")
  main(t)
  grow_assist(t, g, "lrig_assist_right")
  t:expect(t:wait(HINT_TARGET))
  local o = t:request().options
  t:expect(#o == 1 and o[1] == v)
  t:expect(t:answer(v))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(v, 0, "hand") and t:count(0, "trash") == 2)
end)

-- ── 10 とこ (어시스트 Lv2) ──

case("D02-10: 「２体まで」라 1체만 바니시해도 된다", "WXDi-D02-10LA FAQ 1", function(t)
  d02(t, {"04", "05", "09"})
  local g = t:put(N["10"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  local o = t:put(OPP, 1, "signi_center")
  main(t)
  grow_assist(t, g, "lrig_assist_right")
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_TARGET, o)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(o, 1, "ena"))
end)

-- ── 13 アンジュ ──

case("D02-13: 【出】 상대 시그니가 없어도 1장 뽑는다", "WXDi-D02-13A FAQ 2", function(t)
  d02(t, {"12"})
  local g = t:put(N["13"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  t:begin(0, PHASE_GROW)
  pick(t, HINT_GROW, g)
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(not t:saw(HINT_TARGET) and t:count(0, "hand") == 1)
end)

-- ── 16 とこ ──

case("D02-16: 【チーム起】 ＜バーチャル＞ 1체를 트래시에 두고 상대 시그니 －3000", "WXDi-D02-16T", function(t)
  local toko = d02(t, {"16", "01", "05"})
  local v = t:put(VIRT, 0, "signi_left")
  local o = t:put(OPP, 1, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, toko)))
  pick(t, HINT_SELECT, v)
  pick(t, HINT_TARGET, o)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(v, 0, "trash") and t:is_in(o, 1, "ena"), "3000 → 0: 룰로 바니시")
end)

case("D02-16: 【出】 트래시의 ＜バーチャル＞가 1장이어도 된다", "WXDi-D02-16T FAQ 2", function(t)
  d02(t, {"15"})
  local v = t:put(VIRT, 0, "trash")
  local g = t:put(N["16"], 0, "lrig_deck")
  t:card{cid = 103, power = 1000, level = 1, color = COLOR_BLACK, classes = {"奏羅：宇宙"}}
  t:fill(103, 0, "ena", 2)
  t:begin(0, PHASE_GROW)
  pick(t, HINT_GROW, g)
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_TARGET, v)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(v, 0, "hand"))
end)

-- ── 18 リゼ (어시스트 Lv2) ──

case("D02-18: 5장 중 ＜バーチャル＞ 2장을 내고 【出】은 발동하지 않는다", "WXDi-D02-18AT", function(t)
  d02(t, {"13", "17", "08"}, {no_deck = true})
  t:fill(FILL, 0, "main_deck", 3)
  local v1 = t:put(N["21"], 0, "main_deck")
  local v2 = t:put(N["23"], 0, "main_deck")
  t:fill(FILL, 0, "ena", 4)
  local g = t:put(N["18"], 0, "lrig_deck")
  main(t)
  grow_assist(t, g, "lrig_assist_left")
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_SELECT, v1)
  t:expect(t:wait(HINT_ZONE))
  t:expect(t:answer(t:request().options[1]))
  pick(t, HINT_SELECT, v2)
  t:expect(t:wait(HINT_ZONE))
  t:expect(t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_ORDER))
  t:expect(t:answer(table.unpack(t:request().options)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(not t:saw(HINT_USE_TRIGGER), "江良의 【出】은 발동하지 않는다")
  t:expect(t:is_in(v1, 0, "signi_left") or t:is_in(v1, 0, "signi_center") or t:is_in(v1, 0, "signi_right"))
  t:expect(t:count(0, "main_deck") == 3)
end)

-- ── 19 サンバ・カーニバル ──

local function samba(t, lrigs)
  d02(t, lrigs)
  local p = t:put(N["19"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 5)
  return p
end

case("D02-19: 상대 시그니가 1체뿐이면 두 효과 모두 그것을 고르고 트래시로", "WXDi-D02-19LAT FAQ 2", function(t)
  local p = samba(t, {"04", "06", "09"})
  local o = t:put(OPP, 1, "signi_center")
  local v = t:put(VIRT, 0, "trash")
  main(t)
  local act = t:action(ACT_USE, p)
  t:expect(act ~= nil, "＜さんばか＞ 전원 Lv1 이상")
  t:expect(t:answer(act))
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_TARGET, o)
  pick(t, HINT_TARGET, o)
  pick(t, HINT_TARGET, v)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(o, 1, "trash") and t:is_in(v, 0, "hand") and t:is_in(p, 0, "exclude"))
end)

case("D02-19: 레벨 0 루리그가 있으면 쓸 수 없다", "WXDi-D02-19LAT FAQ 1", function(t)
  local p = samba(t, {"04", "05", "09"})
  main(t)
  t:expect(t:action(ACT_USE, p) == nil)
end)

-- ── 20 勇気ちひろ ──

case("D02-20: ＜バーチャル＞ 3체 이상(자신 포함)이면 +5000", "WXDi-D02-20", function(t)
  d02(t, {"04"})
  local c = t:put(N["20"], 0, "signi_left")
  t:put(VIRT, 0, "signi_center")
  t:expect(t:power(c) == 3000)
  t:put(VIRT, 0, "signi_right")
  t:expect(t:power(c) == 8000)
end)

-- ── 21 宇志海いちご ──

case("D02-21: 공개한 ＜バーチャル＞을 그대로 뽑는다. 아니면 뽑지 않는다", "WXDi-D02-21 FAQ 1·2", function(t)
  for _, hit in ipairs{true, false} do
    d02(t, {"04"})
    local c = t:put(N["21"], 0, "signi_left")
    local top = t:put(hit and VIRT or FILL, 0, "main_deck")
    t:begin(0, PHASE_ATTACK)
    pick(t, HINT_ATTACK_SIGNI, c)
    t:expect(t:wait(HINT_ATTACK_LRIG))
    t:expect(t:is_in(top, 0, "hand") == hit and t:is_in(top, 0, "main_deck") ~= hit)
  end
end)

-- ── 22 森中花咲 ──

case("D02-22: 【出】 코스트로 낸 江良를 대상으로 장에 낸다", "WXDi-D02-22 FAQ 1", function(t)
  d02(t, {"04"})
  local c = t:put(N["22"], 0, "hand")
  local era = t:put(N["23"], 0, "ena")
  t:card{cid = 103, power = 1000, level = 1, color = COLOR_BLACK, classes = {"奏羅：宇宙"}}
  t:put(103, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, c, "signi_left")))
  pick(t, HINT_USE_TRIGGER, 1)
  pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
  pick(t, HINT_TARGET, era)
  t:expect(t:wait(HINT_ZONE))
  t:expect(t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(era, 0, "signi_center") or t:is_in(era, 0, "signi_right"))
end)

-- ── 24 樋口楓 ──

case("D02-24: 중앙의 ＜バーチャル＞ +3000(자신 포함), 바니시되면 그때의 ＜バーチャル＞만 +3000", "WXDi-D02-24 FAQ 1·2", function(t)
  d02(t, {"04"})
  local k = t:put(N["24"], 0, "signi_center")
  local v = t:put(VIRT, 0, "signi_left")
  t:expect(t:power(k) == 13000 and t:power(v) == 1000)
  local late = t:put(VIRT, 0, "hand")
  t:card{cid = 104, type = TYPE_SPELL, color = COLOR_WHITE}
  t:script(104, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.Banish(tc) end end)
  c:RegisterEffect(e1)
end
]])
  local sp = t:put(104, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  pick(t, HINT_TARGET, k)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(v) == 4000)
  t:expect(t:answer(t:action(ACT_PLAY, late, "signi_right")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(late) == 1000, "나중에 나온 시그니는 아니다")
end)

-- ── 25 静凛 ──

case("D02-25: 업 상태여도 【自】가 발동해 《ターン１回》를 쓴다", "WXDi-D02-25 FAQ 1", function(t)
  d02(t, {"04"})
  local rin = t:put(N["25"], 0, "signi_left")
  local v = t:put(VIRT, 0, "signi_center")
  local v2 = t:put(VIRT, 0, "signi_right")
  t:card{cid = 104, type = TYPE_SPELL, color = COLOR_WHITE}
  t:script(104, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.SendToTrash(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e1)
end
]])
  local s1, s2 = t:put(104, 0, "hand"), t:put(104, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, s1)))
  pick(t, HINT_TARGET, v)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:flags(rin) & CF_DOWN == 0)
  -- 【起】《ダウン》으로 다운한 뒤 다시 시그니가 떠나도 이번 턴에는 업하지 않는다
  t:expect(t:answer(t:action(ACT_ABILITY, rin)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:flags(rin) & CF_DOWN ~= 0 and t:count(0, "trash") == 7)
  t:expect(t:answer(t:action(ACT_USE, s2)))
  pick(t, HINT_TARGET, v2)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:flags(rin) & CF_DOWN ~= 0, "《ターン１回》")
end)

-- ── 29 ワンダー・ランド ──

case("D02-29: 흑 시그니만, ＜さんばか＞ 3체면 백도. 코스트로 낸 시그니도 대상", "WXDi-D02-29 FAQ 1", function(t)
  for _, team in ipairs{false, true} do
    d02(t, team and {"04", "05", "08"} or {"04"})
    t:card{cid = 103, power = 1000, level = 1, color = COLOR_BLACK, classes = {"奏羅：宇宙"}}
    local b = t:put(103, 0, "ena")
    local r = t:put(OPP, 0, "ena")  -- 《無》용. 백·흑이 아니라 후보가 아니다
    local w = t:put(VIRT, 0, "trash")
    local sp = t:put(N["29"], 0, "hand")
    main(t)
    t:expect(t:answer(t:action(ACT_USE, sp)))
    pick(t, HINT_PAY_ENA, b, r)
    t:expect(t:wait(HINT_TARGET))
    local o = t:request().options
    t:expect(#o == (team and 2 or 1))
    t:expect(t:answer(b))
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:is_in(b, 0, "hand") and t:is_in(w, 0, "trash"))
  end
end)
