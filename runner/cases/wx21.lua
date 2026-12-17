-- WX21 부스터 카드 스크립트 케이스(감염 상태 시그니가 바니시되면 트래시, ＜天使＞ 색 종류 조건). 근거는 카드별 FAQ(cards.json)

local WS, OPP, SP = 200000, 101000, 300191
local NANA5, TAW4 = 300190, 300192

local function wd(t, lrig)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_GREEN, 1)
  t:lrig(NANA5, 5, 12, {"ナナシ"}, COLOR_BLACK)
  t:lrig(TAW4, 4, 11, {"タウィル"}, COLOR_RED)
  t:card{cid = SP, type = TYPE_SPELL, color = COLOR_BLACK}
  t:script(SP, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
  end)
  c:RegisterEffect(e1)
end]])
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(NANA5, 1, "lrig_center")
  return t:put(lrig or t:no("WX21-005"), 0, "lrig_center")
end

case("ナナシ 其ノ後: 상대의 감염 상태인 시그니가 바니시되면 트래시에", "WX21-005", function(t)
  wd(t)
  local a, b = t:put(OPP, 1, "signi_left"), t:put(OPP, 1, "signi_center")
  t:place_virus(1, "signi_left")
  local sp = t:put(SP, 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:step()
  while t:request().hint ~= HINT_MAIN do
    local r = t:request()
    t:expect(t:answer(table.unpack(r.options, 1, r.min)) or t:answer(t:action(ACT_END)))
    t:step()
  end
  t:expect(t:is_in(a, 1, "trash") and t:is_in(b, 1, "ena"), ("감염만 트래시 a=%s b=%s inf=%s"):format(tostring(t:is_in(a,1,"ena")), tostring(t:is_in(b,1,"ena")), tostring(t:virus(1,"signi_left"))))
end)

case("神技の鞭刑 ≡アナフィエル≡: ＜天使＞의 색이 2종류 이상이면 바니시", "WX21-051", function(t)
  for _, two in ipairs{true, false} do
    wd(t, TAW4)
    t:put(t:no("WX21-055"), 0, "signi_left")  -- 青 ＜天使＞
    if not two then t:move(t:cards(0, "signi_left")[1], 0, "trash") end
    local x = t:put(OPP, 1, "signi_center")
    local h = t:put(t:no("WX21-051"), 0, "hand")
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:answer(t:action(ACT_PLAY, h, "signi_center")))
    t:step()
    while t:request().hint ~= HINT_MAIN do
      local r = t:request()
      t:expect(r.hint == HINT_TARGET and t:answer(x) or t:answer(table.unpack(r.options, 1, r.min)))
      t:step()
    end
    t:expect(t:is_in(x, 1, "signi_center") == not two, two and "바니시" or "남는다")
  end
end)

-- 荒ぶる海洋　§ポセイドナ§: 【出】로 트래시의 ＜天使＞를 아래에 둔다. 답할 것을 고른다
local function poseidona(t, under_no)
  wd(t, TAW4)
  local u = t:put(t:no(under_no), 0, "trash")
  local h = t:put(t:no("WX21-024"), 0, "hand")
  return u, h
end

local function play_poseidona(t, u, h)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, h, "signi_center")))
  t:step()
  while t:request().hint ~= HINT_MAIN do
    local r = t:request()
    t:expect(r.hint == HINT_TARGET and t:answer(u) or t:answer(table.unpack(r.options, 1, r.min)) or t:answer(t:action(ACT_END)))
    t:step()
  end
end

case("§ポセイドナ§: 아래 ＜天使＞의 【常】을 얻는다", "WX21-024", function(t)
  local u, h = poseidona(t, "WX03-037")  -- 【常】 他の＜天使＞ ＋2000
  local x = t:put(t:no("WX21-055"), 0, "signi_left")
  t:expect(t:power(x) == 3000, "트래시에선 효과 없음")
  play_poseidona(t, u, h)
  t:expect(t:is_in(h, 0, "signi_center"), "장에 남는다")
  t:expect(t:power(x) == 5000, ("얻은 【常】 ＋2000 power=%d"):format(t:power(x)))
  t:expect(t:power(h) == 12000, ("자기 자신은 他 아님 power=%d"):format(t:power(h)))
  local g = t:granted(h)
  t:expect(#g == 1 and g[1] == t:no("WX03-037") * 32 + 16, "좌측 칸에 아크홀드의 【常】 설명")  -- aux.Ability(id, 0)
end)

case("§ポセイドナ§: 아래 카드의 한정 조건도 얻어 룰 처리로 트래시", "WX21-024 FAQ 2", function(t)
  local u, h = poseidona(t, "WD13-013")  -- タマ限定
  play_poseidona(t, u, h)
  t:expect(t:is_in(h, 0, "trash"), "タマ限定을 얻어 트래시")
end)

case("羅原姫 Ｚｒ: 트래시 10장은 같은 이름을 한 장씩만 후보로 보여 준다(코스트로 낸 시그니 포함)", "WX21-026 FAQ 5", function(t)
  for _, kinds in ipairs{11, 9} do
    wd(t, TAW4)
    for i = 1, kinds do t:signi(203200 + i, 1000, COLOR_BLUE, 1) end
    local zr = t:put(t:no("WX21-026"), 0, "trash")
    for i = 2, kinds do t:fill(203200 + i, 0, "trash", 3) end
    t:fill(203201, 0, "ena", 2)  -- 첫째 이름은 코스트로만 트래시에 간다
    t:begin(0, PHASE_ATTACK)
    t:expect(t:wait(HINT_PRE_ATTACK))
    t:expect(t:answer(t:action(ACT_ABILITY, zr, 0)))
    t:expect(t:wait(HINT_PAY_ENA) and t:answer(table.unpack(t:cards(0, "ena"))))
    if kinds < 10 then
      t:expect(t:wait(HINT_PRE_ATTACK) and not t:saw(HINT_SELECT), "10종류가 안 되면 묻지 않는다")
      t:expect(t:is_in(zr, 0, "trash"))
    else
      t:expect(t:wait(HINT_SELECT))
      local opts, seen = t:request().options, {}
      for _, c in ipairs(opts) do
        t:expect(not seen[t:cid(c)], "같은 이름이 한 번만")
        seen[t:cid(c)] = true
      end
      t:expect(#opts == 11 and seen[203201], "11종류 " .. #opts)
      t:expect(not t:answer(table.unpack(opts, 1, 9)), "9장은 안 된다")
      t:expect(t:answer(table.unpack(opts, 1, 10)))
      t:expect(t:wait(HINT_ZONE) and t:answer(t:request().options[1]))
      t:expect(t:wait(HINT_PRE_ATTACK) and t:count(0, "main_deck") == 25, "덱 15 + 10")
      t:expect(not t:is_in(zr, 0, "trash"), "장에 나온다")
    end
  end
end)
