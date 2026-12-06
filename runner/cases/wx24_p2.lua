-- WX24-P2 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

local function p2(t, center)
  t:start{db = true, seed = 1}
  for i = 1, 94 do N[("%03d"):format(i)] = t:no(("WX24-P2-%03d"):format(i)) end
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
-- lrig_attacker: 그 플레이어는 루리그 어택 스텝에 센터로 어택한다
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

-- ── 「アタックフェイズ終了時」 080 BUNNY CHARGE ──

case("P2-080: 이 턴의 어택 페이즈 종료 시 패의 레벨 2 이하 ＜遊具＞를 장에 낸다", "WX24-P2-080, WX24-P2-075 FAQ 1", function(t)
  p2(t)
  local sp = t:put(N["080"], 0, "hand")
  local a = t:put(N["074"], 0, "hand")  -- 壱ノ遊　フウリン(레벨 1 ＜遊具＞)
  local b = t:put(N["074"], 0, "hand")
  t:fill(t:no("WX24-P1-022"), 0, "ena", 1)  -- 청 에나(スノー・サークル)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(drive(t, HINT_MAIN, 0), "2장 뽑고 1장 버린다")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 1), "상대 턴까지")
  t:expect(t:is_in(a, 0, "signi_left") or t:is_in(a, 0, "signi_center") or t:is_in(a, 0, "signi_right")
    or t:is_in(b, 0, "signi_left") or t:is_in(b, 0, "signi_center") or t:is_in(b, 0, "signi_right"), "어택 페이즈 종료 시 장에 나왔다")
end)

-- ── 「あなたの効果によって場に出ていた」 064 弐ノ遊　ペープサート ──

case("P2-064: 내 효과로 나온 턴의 끝에 ＋5000(다음 상대 턴 끝까지)", "WX24-P2-064", function(t)
  p2(t)
  local k = t:put(N["090"], 0, "signi_left")  -- 壱ノ遊　カゲエ: 【起】《無》 자신을 트래시 → 트래시의 레벨 2 이상 ＜遊具＞를 장에
  local p = t:put(N["064"], 0, "trash")
  t:fill(FILL, 0, "ena", 1)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_ABILITY, k, 0)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:power(p) == 8000, "나온 직후 8000")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 1))
  t:expect(t:power(p) == 13000, "턴 끝에 ＋5000")
end)

case("P2-064: 패에서 그냥 내면 오르지 않는다", "WX24-P2-064", function(t)
  p2(t)
  local p = t:put(N["064"], 0, "hand")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_PLAY, p, "signi_left")))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 1))
  t:expect(t:power(p) == 8000, "효과로 나온 것이 아니다")
end)

-- ── 【ガード】 대신 에나의 ＜植物＞ 026 参式　一衣 ──

case("P2-026: 【ガード】할 때 가드 카드 대신 에나의 ＜植物＞ 시그니를 트래시에", "WX24-P2-026", function(t)
  p2(t, t:no("WX24-P2-026"))
  local plant = t:put(N["081"], 0, "ena")  -- 羅植　ボンサイ
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local r = drive(t, HINT_GUARD, 0, 1)
  t:expect(r, "가드를 묻는다")
  local found = false
  for _, o in ipairs(r and r.options or {}) do if o == plant then found = true end end
  t:expect(found, "에나의 ＜植物＞가 후보")
  t:expect(t:answer(plant))
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(plant, 0, "trash"), "트래시로")
  t:expect(t:count(0, "life_cloth") == 5, "데미지를 막았다")
end)

-- ── aux.ArtsDiscount 008 加持祈禱 ──

case("P2-008: 루리그 덱의 녹색 아츠를 루리그 트래시에 두면 《緑×3》 줄어 에나 없이 쓴다", "WX24-P2-008", function(t)
  p2(t)
  local w = t:put(N["008"], 0, "lrig_deck")
  local g = t:put(N["037"], 0, "lrig_deck")  -- 蔓巻発条(녹색 아츠)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_PRE_ATTACK, 0)
  t:expect(r and t:answer(t:action(ACT_USE, w)), "에나 0장이어도 쓸 수 있다")
  drive(t, HINT_ATTACK_LRIG, 0)
  t:expect(t:is_in(g, 0, "lrig_trash"), "코스트로 루리그 트래시에")
  t:expect(t:is_in(w, 0, "lrig_trash"), "가지기도도 썼다")
end)
