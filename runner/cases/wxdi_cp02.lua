-- WXDi-CP02(블루 아카이브 DIVA) 부스터 카드 스크립트 케이스.
-- 근거: 카드별 FAQ(cards.json), 카드 텍스트, 용어집·룰 가이드

local N = {}  -- 번호 → cid
local FILL, OPP8, OPP12 = 100, 101, 102

local function cp02(t, opp_hand)
  t:start{db = true, seed = 1}
  for i = 1, 102 do
    local ok, cid = pcall(function() return t:no(("WXDi-CP02-%03d"):format(i)) end)
    if ok and cid and cid > 0 then N[("%03d"):format(i)] = cid end
  end
  N["TK01A"] = t:no("WXDi-CP02-TK01A")
  N["TK02A"] = t:no("WXDi-CP02-TK02A")
  N["TK03A"] = t:no("WXDi-CP02-TK03A")
  N["TK03B"] = t:no("WXDi-CP02-TK03B")
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP8, 8000, COLOR_RED, 2)
  t:signi(OPP12, 12000, COLOR_RED, 3)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 15)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  if opp_hand then t:fill(FILL, 1, "hand", opp_hand) end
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

-- ── 피스: Duel.GetUsedCards(p, true) + Duel.GainBond(p, cid) ──

case("CP02-005+001: 連邦生徒会로 공개 시그니 絆 자동 획득 + 다음 턴 ティーパーティー 사용 조건 충족", "WXDi-CP02-001, WXDi-CP02-005", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  t:put(N["024"], 0, "lrig_assist_left")
  t:put(t:no("WXDi-D01-009"), 0, "lrig_assist_right")
  local renpo = t:put(N["005"], 0, "lrig_deck")
  local tea = t:put(N["001"], 0, "lrig_deck")
  t:put(N["051"], 0, "main_deck") -- 맨 위 <ブルアカ> 시그니
  t:fill(FILL, 0, "ena", 4)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(not t:action(ACT_USE, tea), "連邦生徒会 미사용 시 ティーパーティー 사용 불가")
  t:expect(t:answer(t:action(ACT_USE, renpo)))
  -- 3장 중 c4598 선택 → 패에 넣고 자동으로 絆 획득
  local r = drive(t, HINT_MAIN, 0)
  t:expect(r, "메인 페이즈 복귀")
  local b = t:bonds(0)
  t:expect(#b == 1 and b[1] == N["051"], "공개한 생도(歌住サクラコ)의 絆 자동 획득")
  t:expect(t:action(ACT_USE, tea), "같은 턴에도 連邦生徒会 사용 직후 ティーパーティー 사용 가능")
  -- 턴을 넘겨 다음 내 턴에도 used_this_game으로 ティーパーティー 사용 가능
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 1), "상대 메인 페이즈")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 0), "다음 내 메인 페이즈")
  t:expect(t:action(ACT_USE, tea), "이 게임 중 連邦生徒会 사용 이력으로 ティーパーティー 사용 가능")
end)

-- ── ペロロ人形: EFFECT_REDIRECT_ATTACK + 배틀/효과 EFFECT_LEAVE_GUARD ──

case("CP02-TK01A: ペロロ人形은 정면이 빈 상대 시그니의 어택도 자신 존으로 유도하고, 업 상태면 배틀 배니시 대신 다운한다", "WXDi-CP02-TK01A FAQ 1, 4", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  local peroro = t:put(N["TK01A"], 0, "signi_left")
  local atk = t:put(OPP12, 1, "signi_left") -- 정면은 0의 signi_right (빈 존)
  local lc_before = t:count(0, "life_cloth")
  t:begin(1, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_SIGNI, 1)
  t:expect(r, "상대 시그니 어택 스텝")
  t:expect(t:answer(atk))
  t:expect(drive(t, HINT_ATTACK_LRIG, 1), "루리그 어택 스텝")
  t:expect(t:count(0, "life_cloth") == lc_before, "리다이렉트되어 라이프 데미지 없음")
  t:expect(t:is_in(peroro, 0, "signi_left") and (t:flags(peroro) & CF_DOWN) ~= 0, "대신 다운되어 장에 남음")
  -- 상대 턴 종료 시 게임에서 제외
  t:expect(drive(t, HINT_MAIN, 0), "내 메인 페이즈")
  t:expect(t:is_in(peroro, 0, "exclude"), "상대 턴 종료 시 게임에서 제외됨")
end)

case("CP02-TK01A: 업 상태 ペロロ人形이 【ランサー】 시그니(雨雲号)와 배틀해 대신 다운해도 배니시는 일어나 【ランサー】와 バニッシュ時 능력이 발동한다", "WXDi-CP02-TK01A FAQ 4, WXDi-CP02-TK02A", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  local peroro = t:put(N["TK01A"], 0, "signi_center")
  -- 雨雲号(TK02A, 파워 10000, 【ランサー】 + 배틀 배니시 시 10000 이하 배니시)로 어택
  local ama = t:put(N["TK02A"], 1, "signi_center")
  local lc_before = t:count(0, "life_cloth")
  t:begin(1, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_SIGNI, 1)
  t:expect(t:answer(ama))
  t:expect(drive(t, HINT_ATTACK_LRIG, 1), "루리그 어택 스텝")
  t:expect(t:count(0, "life_cloth") == lc_before - 1, "배니시 자체는 일어나 【ランサー】로 라이프 1 크러시: " .. (lc_before - t:count(0, "life_cloth")))
  t:expect(t:is_in(peroro, 0, "exclude") or t:is_in(peroro, 0, "ena"), "다운된 ペロロ人形이 雨雲号의 バニッシュ時 효과로 2차 배니시됨")
end)

case("CP02-TK01A: 업 상태 ペロロ人形이 상대 효과(바운스)로 장을 떠날 때도 대신 다운해 장에 남는다", "WXDi-CP02-TK01A", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  local peroro = t:put(N["TK01A"], 0, "signi_left")
  t:put(N["024"], 1, "lrig_assist_left")
  local hanako = t:put(N["027"], 1, "lrig_deck")
  t:fill(FILL, 1, "ena", 4)
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_GROW, hanako, "lrig_assist_left")))
  drive(t, HINT_MAIN, 1)
  t:expect(t:is_in(peroro, 0, "signi_left") and (t:flags(peroro) & CF_DOWN) ~= 0, "효과 바운스 대신 다운되어 장에 남음")
end)

-- ── 早瀬ユウカ (CP02-056): 상대 턴 효과 leave_guard ──

case("CP02-056: 早瀬ユウカ는 상대 턴에 상대 효과로 자신 ＜블루아카＞ 시그니가 장을 떠날 때 패 2장 버려 대신 이 능력을 잃는다", "WXDi-CP02-056 FAQ 5, 6", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  local yuuka = t:put(N["056"], 0, "signi_left")
  local mika = t:put(N["052"], 0, "signi_center")
  t:fill(FILL, 0, "hand", 3)
  t:put(N["024"], 1, "lrig_assist_left")
  local hanako = t:put(N["027"], 1, "lrig_deck")
  t:fill(FILL, 1, "ena", 4)
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_GROW, hanako, "lrig_assist_left")))
  local r = drive(t, HINT_TARGET, 1)
  t:expect(r, "바운스 대상 선택")
  t:expect(t:answer(mika))
  drive(t, HINT_MAIN, 1)
  t:expect(t:is_in(mika, 0, "signi_center"), "聖園ミカ가 장에 남음")
  t:expect(t:count(0, "hand") == 1, "패 2장 버림 (3 → 1): " .. t:count(0, "hand"))
  t:expect(t:is_in(yuuka, 0, "signi_left"), "早瀬ユウカ 자신도 장에 있음")
end)

-- ── 狐坂ワカモ (CP02-059): 크러시 시 다음 루리그 어택 스텝 개시 시 크러시 ──

case("CP02-059: 狐坂ワカモ가 라이프 크러시 시 에나 ＜블루아카＞ 3장 트래시하면 다음 루리그 어택 스텝에 1장 크러시", "WXDi-CP02-059 FAQ 2", function(t)
  cp02(t)
  t:put(N["009"], 0, "lrig_center")
  local wakamo = t:put(N["059"], 0, "signi_center")
  t:fill(N["051"], 0, "ena", 3)
  local lc_before = t:count(1, "life_cloth")
  t:begin(0, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_SIGNI, 0)
  t:expect(t:answer(wakamo))
  drive(t, HINT_ATTACK_LRIG, 0)
  t:expect(t:count(1, "life_cloth") == lc_before - 2, "어택 크러시 1 + 루리그 어택 스텝 크러시 1 = 2장: " .. (lc_before - t:count(1, "life_cloth")))
  t:expect(t:count(0, "ena") == 0, "에나 3장 트래시됨")
end)

-- ── 陸八魔アル (CP02-060): 【出】 덱 3장 트래시, 시그니 레벨 모두 같으면 패 전부 버림 ──

case("CP02-060: 陸八魔アル 【出】로 트래시된 시그니 레벨이 모두 같으면 패를 전부 버린다", "WXDi-CP02-060 FAQ 1, 2", function(t)
  cp02(t)
  t:put(N["010"], 0, "lrig_center")
  local aru = t:put(N["060"], 0, "hand")
  t:fill(FILL, 0, "hand", 2)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, aru, "signi_center")))
  drive(t, HINT_MAIN, 0)
  t:expect(t:count(0, "hand") == 0, "레벨 모두 같음(1,1,1) → 패 전부 버림")
end)

case("CP02-060: 陸八魔アル 【出】로 트래시된 시그니 레벨이 다르면 패를 버리지 않는다", "WXDi-CP02-060 FAQ 1", function(t)
  cp02(t)
  t:put(N["010"], 0, "lrig_center")
  local aru = t:put(N["060"], 0, "hand")
  t:fill(FILL, 0, "hand", 2)
  t:put(OPP8, 0, "main_deck") -- 맨 위 레벨 2, 그 아래 레벨 1들
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, aru, "signi_center")))
  drive(t, HINT_MAIN, 0)
  t:expect(t:count(0, "hand") == 2, "레벨 다름(2,1,1) → 패 유지")
end)

-- ── 棗イロハ (CP02-061) + 虎丸 (CP02-TK03A) ──

case("CP02-061+TK03A: 棗イロハ 아래에 虎丸을 두면 파워 +5000과 어택 개시 시 2체 -3000을 얻는다", "WXDi-CP02-061, WXDi-CP02-TK03A", function(t)
  cp02(t)
  t:put(N["010"], 0, "lrig_center")
  local iroha = t:put(N["061"], 0, "signi_center")
  t:fill(N["051"], 0, "hand", 2)
  local o1 = t:put(OPP8, 1, "signi_left")
  local o2 = t:put(OPP8, 1, "signi_right")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(iroha) == 10000, "虎丸 전 파워 10000")
  t:expect(t:answer(t:action(ACT_ABILITY, iroha, 0)))
  drive(t, HINT_MAIN, 0)
  t:expect(t:power(iroha) == 15000, "虎丸 장착 후 파워 +5000 = 15000: " .. t:power(iroha))
  t:expect(t:answer(t:action(ACT_END)))
  -- 어택 페이즈 개시 시 虎丸 부여 【自】 대상 선택 (2체 선택)
  local r = drive(t, HINT_TARGET, 0)
  t:expect(r, "虎丸 부여 【自】 대상 선택")
  t:expect(t:answer(o1, o2))
  drive(t, HINT_ATTACK_SIGNI, 0)
  t:expect(t:power(o1) == 5000 and t:power(o2) == 5000, "虎丸 부여 【自】로 상대 2체 -3000")
end)

-- ── 黒舘ハルナ (CP02-062): 【絆出】 EFFECT_DOUBLE_MINUS ──

case("CP02-062: 黒舘ハルナ 【絆出】로 대상 시그니에 대한 내 파워 마이너스가 2배가 된다", "WXDi-CP02-062", function(t)
  cp02(t)
  t:put(N["010"], 0, "lrig_center")
  t:gain_bond(0, N["062"])
  local haruna = t:put(N["062"], 0, "hand")
  t:fill(N["051"], 0, "trash", 5)
  t:fill(N["062"], 0, "ena", 2)
  local o = t:put(OPP12, 1, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, haruna, "signi_center")))
  drive(t, HINT_MAIN, 0)
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_ATTACK_SIGNI, 0)
  t:expect(t:power(o) == 2000, "12000 - 5000*2 = 2000: " .. t:power(o))
end)

-- ── 銀鏡イオリ[一網打尽] (CP02-047): 3회 반복(-5000 + 상대 덱 2장 트래시) ──

case("CP02-047: 銀鏡イオリ[一網打尽]는 3회 반복하여 합계 -15000과 상대 덱 6장 트래시", "WXDi-CP02-047", function(t)
  cp02(t)
  t:put(N["010"], 0, "lrig_center")
  t:put(N["045"], 0, "lrig_assist_left")
  local iori = t:put(N["047"], 0, "lrig_deck")
  local o = t:put(OPP12, 1, "signi_center")
  t:fill(N["062"], 0, "ena", 3)
  local deck_before = t:count(1, "main_deck")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_GROW, iori, "lrig_assist_left")))
  drive(t, HINT_MAIN, 0)
  t:expect(not t:is_in(o, 1, "signi_center"), "3회 -5000으로 파워 0 이하 배니시")
  t:expect(t:count(1, "main_deck") == deck_before - 6, "3회 x 2장 = 6장 트래시: " .. (deck_before - t:count(1, "main_deck")))
end)

-- ── 古関ウイ (CP02-068): 내 턴 내 효과로 상대 시그니 바운스 시 덱 위 공개 → <ブルアカ>면 EC1 ──

case("CP02-068: 古関ウイ는 내 턴 내 효과로 상대 시그니가 패로 돌아갈 때 덱 위 ＜블루아카＞면 EC1", "WXDi-CP02-068", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  t:put(N["068"], 0, "signi_left")
  local o = t:put(OPP8, 1, "signi_center")
  t:put(N["051"], 0, "main_deck") -- 맨 위 <ブルアカ>
  t:put(N["023"], 0, "lrig_assist_left")
  local hanako = t:put(N["024"], 0, "lrig_deck")
  local ena_before = t:count(0, "ena")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_GROW, hanako, "lrig_assist_left")))
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(o, 1, "hand"), "상대 시그니 바운스됨")
  t:expect(t:count(0, "ena") == ena_before + 1, "古関ウイ로 EC1")
end)

-- ── 天雨アコ (CP02-102): 【絆出】 파워 0 이하 배니시 → 에나 대신 트래시 ──

case("CP02-102: 天雨アコ 【絆出】 턴에 파워 0 이하로 배니시된 상대 시그니는 에나 대신 트래시에 놓인다", "WXDi-CP02-102", function(t)
  cp02(t)
  t:put(N["010"], 0, "lrig_center")
  t:gain_bond(0, N["102"])
  local ako = t:put(N["102"], 0, "hand")
  local o = t:put(OPP8, 1, "signi_center")
  t:put(N["044"], 0, "lrig_assist_left")
  local iori = t:put(N["045"], 0, "lrig_deck") -- -8000
  t:fill(N["102"], 0, "ena", 3)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, ako, "signi_center")))
  drive(t, HINT_MAIN, 0)
  t:expect(t:answer(t:action(ACT_GROW, iori, "lrig_assist_left")))
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(o, 1, "trash"), "파워 0 이하 배니시 → 에나 대신 트래시")
end)

-- ── ペロロ人形 (TK01A) + 【アサシン】 무시 (FAQ 2) ──

case("CP02-TK01A: 【アサシン】 상대 시그니가 어택해도 ペロロ人形 존으로 리다이렉트되어 【アサシン】이 무시된다", "WXDi-CP02-TK01A FAQ 2", function(t)
  cp02(t)
  t:put(N["007"], 0, "lrig_center")
  local peroro = t:put(N["TK01A"], 0, "signi_left")
  -- 8000 【アサシン】 시그니를 1의 signi_center에 배치 (정면은 빈 존이지만 ペロロ人形으로 리다이렉트)
  local ASN = 103
  t:card{cid = ASN, type = TYPE_SIGNI, power = 8000, level = 2, color = COLOR_RED}
  t:script(ASN, [[
    local s,id=GetID()
    function s.initial_effect(c)
      local e=Effect.CreateEffect(c)
      e:SetType(EFFECT_TYPE_SINGLE)
      e:SetCode(EFFECT_ASSASSIN)
      e:SetRange(LOCATION_SZONE)
      c:RegisterEffect(e)
    end
  ]])
  local atk = t:put(ASN, 1, "signi_center")
  local lc_before = t:count(0, "life_cloth")
  t:begin(1, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_SIGNI, 1)
  t:expect(r, "상대 시그니 어택 스텝")
  t:expect(t:answer(atk))
  t:expect(drive(t, HINT_ATTACK_LRIG, 1), "루리그 어택 스텝")
  t:expect(t:count(0, "life_cloth") == lc_before, "시그니 존 어택이라 【アサシン】 무시, 라이프 데미지 없음")
  t:expect(t:is_in(peroro, 0, "signi_left"), "ペロロ人形(10000)이 8000에게 이겨 장에 남음")
end)

-- ── 猫塚ヒビキ (CP02-055): Duel.GetDiscardedThisTurn ──

case("CP02-055: 이 턴에 패에서 <ブルアカ> 카드를 버렸으면 猫塚ヒビキ 어택 시 상대 패 1장 버리기", "WXDi-CP02-055", function(t)
  cp02(t, 2)
  t:put(N["007"], 0, "lrig_center")
  t:gain_bond(0, N["055"])
  local hibiki = t:put(N["055"], 0, "hand")
  t:fill(N["051"], 0, "hand", 2) -- <ブルアカ> 2장 버리기 코스트
  local o = t:put(OPP12, 1, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, hibiki, "signi_left")))
  drive(t, HINT_MAIN, 0) -- 【絆出】로 <ブルアカ> 2장 버리고 상대 -10000
  t:expect(t:power(o) == 2000, "【絆出】로 상대 -10000")
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_ATTACK_SIGNI, 0) -- 어택 개시 시 【自】로 상대 패 1장 버림 (2→1)
  t:expect(r, "시그니 어택 스텝")
  t:expect(t:count(1, "hand") == 1, "어택 개시 시 【自】로 상대 패 1장 남음")
  t:expect(t:answer(hibiki)) -- 어택 시 GetDiscardedThisTurn으로 추가 1장 버림 (1→0)
  drive(t, HINT_ATTACK_LRIG, 0)
  t:expect(t:count(1, "hand") == 0, "어택 시 GetDiscardedThisTurn으로 상대 패 0장")
end)


case("CP02-025: 阿慈谷ヒフミ 【出】 첫 시그니와 클래스가 같은 무색이 아닌 시그니를 하나 더", "WXDi-CP02-025", function(t)
  cp02(t)
  t:card{cid = 110, power = 1000, level = 1, color = COLOR_RED, classes = {"精武：アーム"}}
  t:card{cid = 111, power = 1000, level = 1, color = 0, classes = {"精武：アーム"}}
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  t:put(N["023"], 0, "lrig_assist_left")
  local h = t:put(N["025"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 4)
  local none, b, a = t:put(111, 0, "main_deck"), t:put(110, 0, "main_deck"), t:put(110, 0, "main_deck")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local g = t:action(ACT_GROW, h, "lrig_assist_left")
  t:expect(g, "그로우할 수 있다")
  t:expect(t:answer(g))
  if t:wait(HINT_SELECT) then t:expect(t:answer(a)) end
  t:expect(t:wait(HINT_SELECT))
  t:expect(#t:request().options == 1 and t:request().options[1] == b, "클래스가 같고 무색이 아닌 것만")
  t:expect(t:answer(b))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:is_in(a, 0, "hand") and t:is_in(b, 0, "hand") and t:is_in(none, 0, "main_deck"))
end)

case("CP02-079: 明星ヒマリ LB, 어택하면 상대가 패 3장을 버릴지 정하고, 안 버리면 무효", "WXDi-CP02-079 ライフバースト", function(t)
  for _, yes in ipairs{0, 1} do
    cp02(t, 4)
    t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
    t:put(N["079"], 0, "life_cloth")
    local a = t:put(OPP8, 1, "signi_left")
    t:begin(1, PHASE_ATTACK)
    -- 시그니가 어택해 LB가 터지고, 루리그를 대상으로 하면 그 루리그의 어택에 걸린다
    t:expect(t:wait(HINT_ATTACK_SIGNI) and t:answer(a))
    t:expect(t:wait(HINT_LIFEBURST) and t:answer(1))
    t:expect(t:wait(HINT_TARGET) and t:answer(t:center(1)))
    t:expect(t:wait(HINT_ATTACK_LRIG) and t:answer(t:center(1)))
    t:expect(t:wait(HINT_SCRIPT) and t:request().player == 1, "어택한 쪽에게 묻는다")
    t:expect(t:answer(yes))
    if yes == 1 then
      local r = drive(t, HINT_DISCARD, 1)
      t:expect(r and r.min == 3 and t:answer(table.unpack(r.options, 1, 3)))
    end
    drive(t, HINT_MAIN, 0)
    t:expect(t:count(0, "life_cloth") == (yes == 1 and 4 or 5), "라이프 " .. t:count(0, "life_cloth"))
  end
end)
