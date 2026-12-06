-- WXDi-P16 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local FILL, BLK, OPP3 = 100, 102, 103

local function p16(t, center)
  t:start{db = true, seed = 1}
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:card{cid = BLK, power = 1000, level = 1, color = COLOR_BLACK}
  t:signi(OPP3, 10000, COLOR_RED, 3)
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

-- ── TK01 インビンシブル・ストーリー ──

case("P16-TK01: 피스/クラフト는 루리그가 1체여도 쓰고, 쓴 뒤 게임에서 제외", "WXDi-P16-TK01 FAQ 1", function(t)
  p16(t)
  local pc = t:put(t:no("WXDi-P16-TK01"), 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 4)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, pc)), "어시스트 루리그 없이 쓴다")
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:is_in(pc, 0, "exclude"), "제외")
end)

-- ── 007 ブラック・サプライズ ──

case("P16-007: 이 턴 내 효과(시그니가 아니어도)의 －는 2배, 바니시되면 트래시로", "WXDi-P16-007 FAQ 1", function(t)
  p16(t, t:no("WXDi-P16-013"))  -- 扉の俯瞰者　ウムル＝トレ(검정)
  t:put(t:no("WXDi-P16-029"), 0, "lrig_assist_left")
  t:put(t:no("WXDi-P16-030"), 0, "lrig_assist_right")
  local pc = t:put(t:no("WXDi-P16-007"), 0, "lrig_deck")
  local sp = t:put(t:no("WXDi-P14-TK05"), 0, "lrig_deck")  -- フェゾーネマジック・ブラック(－8000)
  local o = t:put(OPP3, 1, "signi_left")
  t:fill(BLK, 0, "ena", 3)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, pc)))
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_USE, sp)), "스펠(시그니가 아니다)로 －8000")
  t:expect(drive(t, HINT_MAIN))
  t:expect(t:is_in(o, 1, "trash"), "－16000으로 0 이하 → 바니시되어 트래시")
end)
