-- WX24-P3 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, X, Y, Z = 100, 110, 111, 112

local function p3(t)
  t:start{db = true, seed = 1}
  for i = 1, 93 do N[("%03d"):format(i)] = t:no(("WX24-P3-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  for _, c in ipairs{X, Y, Z} do t:card{cid = c, power = 1000, level = 1, color = COLOR_RED} end
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다. lrig_attacker는 루리그 어택 스텝에 센터로 어택한다
local function drive(t, want, player, lrig_attacker)
  for _ = 1, 120 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if r.hint == HINT_ATTACK_LRIG and r.player == lrig_attacker and #r.options > 0 then t:answer(r.options[1]) goto next end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- ── 【マジックボックス】 072 悪戯の仕込 ──

case("P3-072: 【マジックボックス】 — 덱의 카드가 뒷면으로 시그니 존에(상대는 못 본다), 같은 존에 다시 설치하면 먼저 것은 트래시로", "용어집: マジックボックス", function(t)
  p3(t)
  local cards = {t:put(X, 0, "main_deck"), t:put(Y, 0, "main_deck"), t:put(Z, 0, "main_deck")}
  local s1 = t:put(N["072"], 0, "hand")
  local s2 = t:put(N["072"], 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_USE, s1)))
  t:expect(drive(t, HINT_MAIN, 0))
  local box
  for _, c in ipairs(cards) do
    if not t:is_in(c, 0, "main_deck") then box = c end
  end
  t:expect(box ~= nil, "1장이 덱을 떠났다")
  t:expect(box and not t:is_in(box, 0, "trash") and not t:is_in(box, 0, "hand"), "트래시·패가 아니다(세트 층)")
  t:expect(box and not t:can_see(box, 1), "상대는 내용물을 모른다")
  t:expect(t:answer(t:action(ACT_USE, s2)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(box and t:is_in(box, 0, "trash"), "같은 존에 새로 설치하면 먼저 것은 앞면으로 트래시")
end)

-- ── SetCost 데미지 대체 043 アシスト・ディフェンス ──

case("P3-043: 이 턴 데미지를 받는 경우 대신 업 상태의 어시스트 루리그 2체를 다운해도 된다", "WX24-P3-043", function(t)
  p3(t)
  t:fill(FILL, 0, "main_deck", 10)
  local a = t:put(N["044"], 0, "lrig_assist_left")  -- エルドラ
  local b = t:put(N["045"], 0, "lrig_assist_right")  -- アン
  t:set_flags(a, CF_FROZEN)  -- 다음 업 페이즈에 업하지 않게(다운을 확인하려고)
  t:set_flags(b, CF_FROZEN)
  local pc = t:put(N["043"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_DEFENSE, 0)
  t:expect(r and t:answer(t:action(ACT_USE, pc)), "상대 어택 페이즈에 피스를 쓴다")
  t:expect(drive(t, HINT_SCRIPT, 0, 1) and t:answer(1), "루리그 어택의 데미지 때 대신할지 묻는다")
  t:step()
  t:expect(t:count(0, "life_cloth") == 5, "데미지를 받지 않았다")
  t:expect(t:flags(a) & CF_DOWN ~= 0 and t:flags(b) & CF_DOWN ~= 0, "어시스트 2체 다운")
end)

-- ── 022 エルドラ×マークⅢ BURST 리퀘스트 ──

case("P3-022: 리퀘스트 뒤 원래 라이프 버스트가 있는 카드가 크러시되면 둘 다 발동할지 묻는다", "WX24-P3-022 FAQ 1", function(t)
  p3(t)
  t:fill(FILL, 0, "main_deck", 10)
  local me = t:put(N["022"], 0, "lrig_center")
  t:put(N["088"], 0, "life_cloth")  -- ストラス(라이프 버스트 있음)를 맨 위에
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, me, 0)), "리퀘스트")
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  local n = 0
  for _ = 1, 120 do
    t:step()
    local r = t:request()
    if not r or (r.hint == HINT_MAIN and r.player == 0) then break end
    if r.hint == HINT_LIFEBURST and r.player == 0 then n = n + 1; t:answer(0)
    elseif r.hint == HINT_ATTACK_LRIG and r.player == 1 and #r.options > 0 then t:answer(r.options[1])
    elseif r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE then t:answer(t:action(ACT_END))
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(n == 2, "원래 것과 얻은 것 두 번 묻는다: " .. n)
end)
