-- WX25-CP1 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json), 카드 텍스트, 용어집·룰 가이드

local N = {}  -- 번호(3자리) → cid
local FILL, OPP8 = 100, 101

local function cp1(t, opp_hand)
  t:start{db = true, seed = 1}
  for i = 1, 95 do N[("%03d"):format(i)] = t:no(("WX25-CP1-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP8, 8000, COLOR_RED, 2)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 15)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  if opp_hand then t:fill(FILL, 1, "hand", opp_hand) end
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다. attacker 플레이어는 어택 스텝마다 첫 후보로 어택한다
local function drive(t, want, player, attacker)
  for _ = 1, 200 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if (r.hint == HINT_ATTACK_LRIG or r.hint == HINT_ATTACK_SIGNI) and r.player == attacker and #r.options > 0 then t:answer(r.options[1]) goto next end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- 【起】 하나를 가진 시험 시그니(code는 SetOperation 본문)
local function ignition_card(t, cid, color, code)
  t:card{cid = cid, power = 1000, level = 1, color = color}
  t:script(cid, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
]] .. code .. [[
  end)
  c:RegisterEffect(e1)
end]])
end

local function use_ability(t, p, c)
  t:begin(p, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, c, 0)))
end

-- ── 【絆】 Duel.GainBond·WX_HINT_BOND ──

case("CP1-034: 絆은 생도 카드명 하나를 선언해 얻는다(후보 밖 카드명은 거부)", "WX25-CP1-034 FAQ 1, 룰 가이드: 絆を獲得する", function(t)
  cp1(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  local a = t:put(N["034"], 0, "lrig_deck")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_USE, a)))
  local r = drive(t, HINT_BOND, 0)
  t:expect(r, "카드명 선언 요청")
  local has = {}
  for _, v in ipairs(r and r.options or {}) do has[v] = true end
  t:expect(has[N["038"]] and has[N["012"]] and not has[N["001"]], "【絆】 능력이 있는 생도(시그니·루리그)만 후보")
  t:expect(not t:answer(N["001"]), "후보 밖 카드명은 거부")
  t:expect(t:answer(N["038"]))
  drive(t, HINT_MAIN, 0)
  local b = t:bonds(0)
  t:expect(#b == 1 and b[1] == N["038"], "선언한 카드명의 絆")
  t:expect(#t:bonds(1) == 0, "상대는 없다")
end)

case("CP1-053: 【絆常】은 그 카드명의 絆을 얻은 순간부터. 다른 카드명의 絆으로는 아니다", "룰 가이드: 絆アイコンの常時能力, 용어집: 絆", function(t)
  cp1(t)
  local h = t:put(N["053"], 0, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(h) == 3000, "絆 없음: " .. t:power(h))
  t:gain_bond(0, N["052"])
  t:expect(t:power(h) == 3000, "다른 카드명(若葉ヒナタ)의 絆: " .. t:power(h))
  t:gain_bond(0, N["053"])
  t:expect(t:power(h) == 7000, "槌永ヒヨリ의 絆: " .. t:power(h))
end)

case("CP1-084: 【絆自】은 絆을 얻은 뒤에만 트리거한다", "룰 가이드: 絆アイコンの自動能力", function(t)
  for _, bond in ipairs{false, true} do
    cp1(t)
    t:put(N["084"], 0, "signi_left")
    local o = t:put(OPP8, 1, "signi_center")
    if bond then t:gain_bond(0, N["084"]) end
    t:begin(0, PHASE_ATTACK)
    t:expect(drive(t, HINT_ATTACK_SIGNI, 0))
    t:expect(t:power(o) == (bond and 6000 or 8000), (bond and "絆 있음" or "絆 없음") .. ": " .. t:power(o))
  end
end)

-- ── EFFECT_DOUBLE_MINUS 겹침(곱)·출처 시그니 label 2 ──

case("CP1-070: 「代わりに２倍」가 둘이면 겹쳐 4배", "WX25-CP1-070 FAQ 1", function(t)
  cp1(t)
  ignition_card(t, 909931, COLOR_BLUE, [[
    local x=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):GetFirst()
    for i=1,2 do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_DOUBLE_MINUS)
      e1:SetLabel(1)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
    aux.AddPower(e,x,-1000)
]])
  local h = t:put(909931, 0, "signi_left")
  local o = t:put(OPP8, 1, "signi_center")
  use_ability(t, 0, h)
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:power(o) == 4000, "－1000이 4배: " .. t:power(o))
end)

case("CP1-089: 「それの効果によって…２倍」는 그 시그니의 효과만", "WX25-CP1-089 카드 텍스트, FAQ 1", function(t)
  cp1(t)
  -- 909932는 자기에게 label 2를 건 뒤 상대 시그니를 －1000, 909933은 그냥 －1000
  ignition_card(t, 909932, COLOR_BLACK, [[
    local x=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):GetFirst()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_DOUBLE_MINUS)
    e1:SetLabel(2)
    e1:SetReset(RESET_PHASE+PHASE_END)
    e:GetHandler():RegisterEffect(e1)
    aux.AddPower(e,x,-1000)
]])
  ignition_card(t, 909933, COLOR_BLACK, [[
    aux.AddPower(e,Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):GetFirst(),-1000)
]])
  local a, b = t:put(909932, 0, "signi_left"), t:put(909933, 0, "signi_right")
  local o = t:put(OPP8, 1, "signi_center")
  use_ability(t, 0, a)
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:power(o) == 6000, "label 2를 가진 시그니의 효과는 2배: " .. t:power(o))
  t:expect(t:answer(t:action(ACT_ABILITY, b, 0)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:power(o) == 5000, "다른 시그니의 효과는 그대로: " .. t:power(o))
end)

-- ── REASON_ATTACK 012 錠前サオリ[et omnia vanitas！] ──

case("CP1-012: 어택으로 크러시하면 그 어택 종료 시 데미지. 【ダブルクラッシュ】여도 한 번", "WX25-CP1-012 FAQ 1·3", function(t)
  for _, double in ipairs{false, true} do
    cp1(t)
    t:put(N["012"], 0, "lrig_center")
    t:card{cid = 909934, power = 8000, level = 1, color = COLOR_WHITE}
    t:script(909934, double and [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_DOUBLE_CRUSH)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
end]] or "local s,id=GetID()\nfunction s.initial_effect(c) end")
    t:put(909934, 0, "signi_center")
    t:begin(0, PHASE_ATTACK)
    -- 크러시된 카드가 에나에 있어 상대는 《無》를 낼 수 있다. 내지 않는다
    local r = drive(t, HINT_SCRIPT, 1, 0)
    t:expect(r and t:answer(0), "그 어택 종료 시 상대에게 묻는다")
    t:expect(drive(t, HINT_ATTACK_LRIG, 0, 0))
    local want = double and 2 or 3
    t:expect(t:count(1, "life_cloth") == want, (double and "2장 크러시 + 데미지 1번" or "크러시 + 데미지") .. ": " .. t:count(1, "life_cloth"))
  end
end)

-- ── Duel.Reface 060 宇沢レイサ ──

case("CP1-060: 상대 효과의 대상이 되면 처리 뒤 뒤집혀 다른 시그니가 되고 받던 효과가 없어진다", "WX25-CP1-060 FAQ 1·2·3", function(t)
  cp1(t)
  ignition_card(t, 909935, COLOR_BLACK, [[
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then aux.AddPower(e,x,-2000) end
]])
  local h = t:put(909935, 0, "signi_left")
  local reisa = t:put(N["060"], 1, "signi_center")
  local hiyori = t:put(N["053"], 1, "signi_left")
  local oid = t:oid(reisa)
  use_ability(t, 0, h)
  local r = drive(t, HINT_TARGET, 0)
  t:expect(r and not t:answer(hiyori), "가능하면 이 시그니를 대상으로(【常】《相手ターン》)")
  t:expect(r and t:answer(reisa))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:is_in(reisa, 1, "signi_center"), "그 자리에 남는다")
  t:expect(t:oid(reisa) ~= oid, "다른 시그니(객체)가 됐다")
  t:expect(t:power(reisa) == 10000, "－2000이 없어졌다: " .. t:power(reisa))
end)

-- ── 데미지를 막을 것 고르기(prevent_damage) 006 諸君、戦列を整えろ ③ ──

case("CP1-006: 「次に…ダメージを受けない」와 【ルリグバリア】가 같이 있으면 어느 쪽으로 막을지 고른다", "WX25-CP1-006 FAQ 3", function(t)
  cp1(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  ignition_card(t, 909936, COLOR_GREEN, [[
    Duel.GainBarrier(tp,1,1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetValue(aux.DAMAGE.LRIG)
    Duel.RegisterEffect(e1,tp)
]])
  local h = t:put(909936, 0, "signi_left")
  use_ability(t, 0, h)
  local r = drive(t, HINT_MODE, 0, 1)
  t:expect(r and #r.options == 2, "두 가지 중 고른다")
  t:expect(r and t:answer(r.options[1]))
  t:expect(drive(t, HINT_MAIN, 0, 1) or t:turn_player() == 1)
  t:expect(t:count(0, "life_cloth") == 5, "데미지를 받지 않았다: " .. t:count(0, "life_cloth"))
end)

-- ── Duel.GetCrushLog 042 尾刃カンナ ──

case("CP1-042: 이 턴에 내 청 ＜ブルアカ＞ 시그니가 크러시한 장수만큼 상대가 버린다", "WX25-CP1-042 카드 텍스트, FAQ 1", function(t)
  cp1(t, 5)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  t:put(N["042"], 0, "signi_left")
  t:put(N["061"], 0, "signi_center")
  t:begin(0, PHASE_ATTACK)
  t:expect(drive(t, HINT_ATTACK_LRIG, 0, 0))
  t:expect(t:count(1, "life_cloth") == 3, "시그니 2체가 크러시: " .. t:count(1, "life_cloth"))
  -- 어택 페이즈 개시 시 1장(모두 ＜ブルアカ＞), 루리그 어택 스텝 개시 시 2장
  t:expect(t:count(1, "hand") == 2, "5 − 1 − 2: " .. t:count(1, "hand"))
end)

-- ── EFFECT_LEAVE_GUARD(FIELD) 039 秤アツコ ──

case("CP1-039: 업 상태의 ＜ブルアカ＞가 상대 효과로 떠나는 경우 《白》를 내고 대신 다운", "WX25-CP1-039 카드 텍스트, FAQ 3", function(t)
  cp1(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  ignition_card(t, 909937, COLOR_RED, [[
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then Duel.SendToHand(x) end
]])
  local h = t:put(909937, 1, "signi_left")
  t:put(N["039"], 0, "signi_left")
  local x = t:put(N["053"], 0, "signi_center")
  t:fill(FILL, 0, "ena", 1)
  use_ability(t, 1, h)
  local r = drive(t, HINT_TARGET, 1)
  t:expect(r and t:answer(x))
  t:expect(drive(t, HINT_MAIN, 1))
  t:expect(t:is_in(x, 0, "signi_center"), "장에 남는다")
  t:expect(t:flags(x) & CF_DOWN ~= 0, "대신 다운")
  t:expect(t:count(0, "ena") == 0, "《白》를 냈다")
end)

-- ── 플레이어에 등록된 효과의 대상 지정 + 「可能ならば対象とする」(EFFECT_MUST_TARGET) ──

case("CP1-060: 상대 장에 있어도, 카드 없이 플레이어에 등록된 지연 효과(WX25-P2-093)가 대상을 고를 수 있다", "WX25-CP1-060 FAQ 1, WX25-P2-093 카드 텍스트(AI 대전 시드 1213 크래시)", function(t)
  cp1(t)
  local hoop = t:no("WX25-P2-093")
  t:put(hoop, 0, "signi_center")
  local y = t:put(hoop, 0, "ena")
  t:put(N["060"], 1, "signi_left")
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_TARGET, 0, 0)
  t:expect(r ~= nil, "어택 종료 시 엔에서 대상을 고른다")
  t:expect(r and t:answer(y))
  t:expect(drive(t, HINT_MAIN, 1, 0) or t:turn_player() == 1, "처리가 끝나고 다음 턴으로 넘어간다")
end)
