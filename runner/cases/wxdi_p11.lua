-- WXDi-P11 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, BLADE = 100, 101, 102

-- 「【起】：対戦相手のライフクロスを２枚クラッシュする」 / 「【起】：対戦相手のシグニ１体を対象とし、トラッシュに置く」
local CRUSH2 = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) Duel.Crush(1-tp,2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.SendToTrash(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e2)
end]]

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 WXDi-D01-004
local function p11(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 84 do N[("%03d"):format(i)] = t:no(("WXDi-P11-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:card{cid = BLADE, power = 1000, level = 1, color = COLOR_RED}
  t:script(BLADE, CRUSH2)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs or {"WXDi-D01-004"}) do out[i] = t:put(t:no(no), 0, zones[i]) end
  return table.unpack(out)
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function pick(t, hint, ...)
  t:expect(t:wait(hint), "힌트 " .. hint)
  t:expect(t:answer(...))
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

-- 지금 메인 페이즈를 끝내고 다음 플레이어의 메인 페이즈까지(사이는 기본 응답)
local function next_main(t)
  t:expect(t:answer(t:action(ACT_END)) and t:wait(HINT_MAIN), "다음 메인")
end

local THREE = {"WXDi-P11-005", "WXDi-P11-029", "WXDi-P11-034"}  -- 백 サシェ·적 カーニバル·녹 アン(【ドリームチーム】 3색)

-- ── 001 FLY ME TO THE FUTURE ──

case("P11-001: ① 직전 턴에 2장 크러시됐으면 바니시하고 2장 뽑는다", "WXDi-P11-001 FAQ 1", function(t)
  for _, crushed in ipairs{true, false} do
    p11(t, THREE)
    local pc = t:put(N["001"], 0, "lrig_deck")
    t:fill(FILL, 0, "ena", 1)
    local o = t:put(OPP, 1, "signi_center")
    local b = t:put(BLADE, 1, "signi_left")
    if crushed then
      main(t, 1)
      t:expect(t:answer(t:action(ACT_ABILITY, b, 0)) and drive(t))
      t:expect(t:count(0, "life_cloth") == 3, "2장 크러시")
      next_main(t)
    else
      main(t, 0)
    end
    local hand = t:count(0, "hand")
    t:expect(t:answer(t:action(ACT_USE, pc)))
    pick(t, HINT_MODE, 0)
    drive(t)
    local left = (t:is_in(o, 1, "signi_center") and 1 or 0) + (t:is_in(b, 1, "signi_left") and 1 or 0)
    t:expect(left == (crushed and 1 or 2), "바니시 " .. tostring(crushed) .. " " .. left)
    t:expect(t:count(0, "hand") == hand + (crushed and 2 or 0), "뽑기 " .. t:count(0, "hand"))
  end
end)

-- ── 002 ミステリアス・チョイス ──

case("P11-002: 상대가 얻은 【自】는 상대가 고르고, 고른 것은 다시 고를 수 없다", "WXDi-P11-002 FAQ 1·2", function(t)
  p11(t, THREE)
  local pc = t:put(N["002"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, pc)) and drive(t))
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_MODE), "상대 턴 종료 시")
  local r = t:request()
  t:expect(r.player == 1 and #r.options == 3, "상대가 3개 중에서 " .. r.player .. " " .. #r.options)
  t:expect(t:answer(0))  -- ① 패가 모자라도 고른 것으로 친다
  t:expect(t:wait(HINT_MODE) and t:request().player == 1)
  t:expect(#t:request().options == 2, "남은 2개")
end)

-- ── 005 白夜の使者　サシェ・モティエ ──

case("P11-005: 다음 상대 턴, 상대는 어택할 때마다 《無》《無》를 낸다", "WXDi-P11-005 FAQ 2", function(t)
  local lc = p11(t, {"WXDi-P11-005"})
  local a, b = t:put(FILL, 1, "signi_left"), t:put(FILL, 1, "signi_right")
  t:fill(FILL, 1, "ena", 3)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, lc, 1)) and drive(t))
  next_main(t)
  t:expect(t:answer(t:action(ACT_END)) and t:wait(HINT_ATTACK_SIGNI))
  t:expect(#t:request().options == 2, "둘 다 낼 수 있다")
  t:expect(t:answer(a))
  t:expect(t:wait(HINT_MAIN), "에나 1장이라 두 번째는 어택 못 한다")
  t:expect(t:count(1, "ena") == 1 and not t:saw(HINT_ATTACK_SIGNI), "《無》《無》만 냈다 " .. t:count(1, "ena"))
  t:expect(t:flags(b) & CF_DOWN == 0, "두 번째 시그니는 어택하지 않았다")
end)

-- ── 006 アロス・ピルルク　MIRA ──

case("P11-006: 버린 시그니를 체크 존에, 턴 종료 시 트래시로", "WXDi-P11-006 FAQ 1", function(t)
  local lc = p11(t, {"WXDi-P11-006"})
  local a = t:put(FILL, 0, "hand")
  t:put(FILL, 0, "hand")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, lc, 0)) and drive(t))
  t:expect(t:count(0, "check") == 2, "버린 2장이 체크 존에 " .. t:count(0, "check"))
  t:expect(t:count(0, "life_cloth") == 5, "라이프 버스트가 아니다")
  next_main(t)
  t:expect(t:count(0, "check") == 0, "턴 종료 시 트래시로 " .. t:count(0, "check"))
end)

case("P11-006: 체크 존이 5장이면 더 놓지 못한다", "WXDi-P11-006 FAQ 2", function(t)
  p11(t, {"WXDi-P11-006"})
  t:fill(FILL, 0, "check", 4)
  local hand = {t:put(FILL, 0, "hand"), t:put(FILL, 0, "hand")}
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, t:center(0), 0)) and drive(t))
  t:expect(t:count(0, "check") == 5, "1장만 " .. t:count(0, "check"))
  t:expect(t:count(0, "trash") == 1)
end)

-- ── 009 ミュウ＝ブロッサム ──

case("P11-009: 지정한 존에는 《無》×5를 내야 놓을 수 있다", "WXDi-P11-009 FAQ 2", function(t)
  for _, ena in ipairs{4, 5} do
    local lc = p11(t, {"WXDi-P11-009"})
    local s = t:put(FILL, 1, "hand")
    t:fill(FILL, 1, "ena", ena)
    main(t, 0)
    t:expect(t:answer(t:action(ACT_ABILITY, lc, 1)))
    t:expect(t:wait(HINT_ZONE))
    local opts = t:request().options
    t:expect(#opts == 3, "빈 존 3개")
    t:expect(t:answer(opts[2]) and drive(t))
    next_main(t)
    t:expect(t:action(ACT_PLAY, s, "signi_left") ~= nil, "다른 존은 그대로")
    t:expect((t:action(ACT_PLAY, s, "signi_center") ~= nil) == (ena == 5), "에나 " .. ena)
    if ena == 5 then
      t:expect(t:answer(t:action(ACT_PLAY, s, "signi_center")) and drive(t))
      t:expect(t:is_in(s, 1, "signi_center") and t:count(1, "ena") == 0, "5장 내고 놓는다")
    end
  end
end)

-- ── 050 融合せし極門　ウトゥルス//メモリア ──

case("P11-050: 패에서는 못 내고 融合の儀 タウィル의 효과로는 낸다", "WXDi-P11-050, WXDi-P11-051", function(t)
  p11(t, {"WXDi-P11-005"})
  local u = t:put(N["050"], 0, "hand")
  local ta = t:put(N["051"], 0, "signi_left")
  t:put(N["078"], 0, "signi_right")
  main(t, 0)
  t:expect(t:action(ACT_PLAY, u, "signi_center") == nil, "패에서 낼 수 없다")
  t:expect(t:answer(t:action(ACT_ABILITY, ta, 0)) and drive(t))
  t:expect(t:is_in(u, 0, "signi_left") or t:is_in(u, 0, "signi_center") or t:is_in(u, 0, "signi_right"), "タウィル 효과로 냈다")
end)

-- ── 063 無心の豪圧 ──

case("P11-063: 중장 デウス의 【出】로 아래에 놓여도 위 시그니 ＋2000", "WXDi-P11-063, WXDi-P11-080", function(t)
  p11(t, {"WXDi-P11-005"})
  local sp = t:put(N["063"], 0, "hand")
  local d = t:put(N["080"], 0, "hand")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_PLAY, d, "signi_center")))
  pick(t, HINT_SELECT, sp)
  drive(t)
  t:expect(#t:under(d) == 1 and t:power(d) == 7000, "＋2000 " .. t:power(d))
end)

-- ── TK01 白羅星姫　サタン ──

case("P11-TK01: 레조나인 クラフト는 장을 떠나면 게임에서 제외", "WXDi-P11-TK01, 용어집: クラフト", function(t)
  p11(t)
  local sat = t:put(t:no("WXDi-P11-TK01"), 0, "signi_center")
  local b = t:put(BLADE, 1, "signi_left")
  main(t, 1)
  t:expect(t:answer(t:action(ACT_ABILITY, b, 1)) and drive(t))
  t:expect(t:is_in(sat, 0, "exclude"), "제외 " .. tostring(t:at(sat)))
end)
