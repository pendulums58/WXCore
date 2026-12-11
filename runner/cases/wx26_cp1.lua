-- WX26-CP1(プリンセッション・オーケストラ SELECTOR)·SPDi47 카드 스크립트 케이스. 근거: 카드별 FAQ(cards.json), 세트 룰 가이드(【歌のカケラ】)

local N = {}
local FILL, OPP8, SHADOW_L = 100, 101, 909961

local function cp1(t)
  t:start{db = true, seed = 1}
  for i = 1, 101 do N[("%03d"):format(i)] = t:no(("WX26-CP1-%03d"):format(i)) end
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

local function contains(list, x)
  for _, v in ipairs(list or {}) do if v == x then return true end end
  return false
end

-- 【シャドウ（ルリグ）】을 가진 시험 시그니(파워 5000)
local function shadow_lrig(t)
  t:card{cid = SHADOW_L, power = 5000, level = 1, color = COLOR_RED}
  t:script(SHADOW_L, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x) return x and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) end)
  c:RegisterEffect(e1)
end]])
end

-- ── 【歌のカケラ】 ──

case("CP1-028: 루리그가 에나의 【歌のカケラ】를 쓴다(그 카드는 트래시, 루리그의 효과라 【シャドウ（ルリグ）】는 대상 밖)", "WX26-CP1-028 FAQ 1·2, 세트 룰 가이드: 歌のカケラ", function(t)
  cp1(t)
  shadow_lrig(t)
  local l = t:put(N["028"], 0, "lrig_center")
  local song = t:put(N["069"], 0, "ena")  -- 日村みかん: 파워 10000 이하 1체 바니시
  local o = t:put(OPP8, 1, "signi_center")
  local sh = t:put(SHADOW_L, 1, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local act = t:action(ACT_ABILITY, l, 0)
  t:expect(act, "【歌のカケラ】를 가진 에나 카드가 있으면 쓸 수 있다")
  t:answer(act)
  local r = drive(t, HINT_TARGET, 0)
  t:expect(r and contains(r.options, o) and not contains(r.options, sh), "【シャドウ（ルリグ）】 시그니는 후보가 아니다")
  if r then t:answer(o) end
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(song, 0, "trash"), "쓴 카드는 트래시")
  t:expect(t:is_in(o, 1, "ena"), "바니시")
  t:expect(t:is_in(sh, 1, "signi_left"), "섀도 시그니는 남는다")
end)

case("CP1-028: 에나에 【歌のカケラ】 카드가 없으면 쓸 수 없다", "WX26-CP1-028", function(t)
  cp1(t)
  local l = t:put(N["028"], 0, "lrig_center")
  t:put(N["045"], 0, "ena")  -- 花の騎士ピュリティ: 【歌のカケラ】 없음
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(not t:action(ACT_ABILITY, l, 0), "【起】를 쓸 수 없다")
end)

case("CP1-101: 《力を貸して！》는 한 턴에 한 번", "WX26-CP1-101", function(t)
  cp1(t)
  t:put(N["028"], 0, "lrig_center")
  local a = t:put(N["101"], 0, "hand")
  local b = t:put(N["101"], 0, "hand")
  t:put(N["078"], 0, "ena")  -- 曽本さき: 카드 2장 뽑기
  t:put(N["045"], 0, "ena")
  t:put(N["049"], 0, "ena")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local hand = t:count(0, "hand")
  t:answer(t:action(ACT_USE, a))
  drive(t, HINT_MAIN, 0)
  t:expect(t:count(0, "hand") == hand - 1 + 2, "【歌のカケラ】로 2장 뽑았다: " .. t:count(0, "hand"))
  t:expect(not t:action(ACT_USE, b), "두 번째는 쓸 수 없다")
end)

-- ── ＜プリオケ＞의 효과로 나왔을 때 ──

case("CP1-054: ＜プリオケ＞ 시그니의 효과로 나왔을 때만 【出】", "WX26-CP1-054", function(t)
  for _, by_signi in ipairs{false, true} do
    cp1(t)
    t:put(N["028"], 0, "lrig_center")  -- 레벨 3(리미트 6)
    local meteor = t:put(N["054"], 0, "hand")
    -- 一条ながせ(ちびキャラ): 이 시그니를 트래시에 두고 패의 《プリンセス・ミーティア（テイクミーハイヤー）》를 낸다
    local nagase = by_signi and t:put(N["087"], 0, "signi_left")
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    if by_signi then
      t:answer(t:action(ACT_ABILITY, nagase, 0))
    else
      t:answer(t:action(ACT_PLAY, meteor, "signi_center"))
    end
    drive(t, HINT_MAIN, 0)
    t:expect(t:power(meteor) == (by_signi and 20000 or 10000), (by_signi and "시그니 효과로" or "손으로") .. " 낸 파워: " .. t:power(meteor))
  end
end)

-- ── 대체: 《プリンセス・ヴィオラ＆ネージュ》 ──

case("CP1-047: 상대 효과로 떠나는 ＜プリオケ＞를 《無》로 지키고 이 능력을 잃는다(두 번째는 못 지킨다)", "WX26-CP1-047 FAQ 1", function(t)
  cp1(t)
  t:card{cid = 909962, power = 1000, level = 1, color = COLOR_RED}
  t:script(909962, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    -- 《プリンセス・ヴィオラ＆ネージュ》(4219) 말고 하나씩 패로
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetCode()~=4219 end,tp,0,LOCATION_SIGNI,nil):Iter() do Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e1)
end]])
  t:put(N["047"], 0, "signi_left")
  local zeal = t:put(N["048"], 0, "signi_center")
  local ripple = t:put(N["051"], 0, "signi_right")
  t:fill(FILL, 0, "ena", 2)
  local src = t:put(909962, 1, "signi_center")
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:answer(t:action(ACT_ABILITY, src, 0))
  local asked = 0
  for _ = 1, 20 do
    t:step()
    local r = t:request()
    if not r or (r.hint == HINT_MAIN and r.player == 1) then break end
    if r.hint == HINT_SCRIPT and r.player == 0 then asked = asked + 1 t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(asked == 1, "한 번만 묻는다: " .. asked)
  local stayed = (t:is_in(zeal, 0, "signi_center") and 1 or 0) + (t:is_in(ripple, 0, "signi_right") and 1 or 0)
  t:expect(stayed == 1, "1체만 남는다(능력을 잃어 두 번째는 못 지킨다): " .. stayed)
  t:expect(t:count(0, "ena") == 1, "《無》를 냈다")
end)

-- ── SPDi47 ──

case("SPDi47-05: 이 턴 상대 시그니가 바니시되면 에나 대신 제외", "SPDi47-05", function(t)
  cp1(t)
  local l = t:put(t:no("SPDi47-05"), 0, "lrig_center")
  for _ = 1, 4 do t:put(N["009"], 0, "lrig_trash") end  -- 리콜렉트 4
  local o = t:put(OPP8, 1, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local act = t:action(ACT_ABILITY, l, 0)  -- 노래 【起】는 에나에 카드가 없어 못 쓰니 《ゲーム１回》가 처음
  t:expect(act, "《ゲーム１回》 【起】")
  t:answer(act)
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(o, 1, "exclude"), "파워 0으로 바니시되어 제외")
end)
