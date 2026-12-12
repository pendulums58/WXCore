-- 능력의 분류(ABILITY_*): 【自】·【出】·【起】·【常】

case("능력 분류: 모든 스크립트의 분류가 카드 텍스트와 맞는다", "설계: 능력 분류", function(t)
  t:start{db = true, seed = 1}
  local marks = {}
  for head, kind in pairs{["自"] = ABILITY_AUTO, ["出"] = ABILITY_ON_PLAY, ["起"] = ABILITY_IGNITION, ["常"] = ABILITY_CONTINUOUS} do
    for _, pre in ipairs{"", "クロス", "チーム", "ドライブ", "絆"} do marks["【" .. pre .. head .. "】"] = kind end
  end
  -- 한국어판 DB는 한글 코드(결정 2026-12-13, tools/icon_codes_ko.json)
  for head, kind in pairs{["자"] = ABILITY_AUTO, ["출"] = ABILITY_ON_PLAY, ["기"] = ABILITY_IGNITION, ["상"] = ABILITY_CONTINUOUS} do
    for _, pre in ipairs{"", "크로스 ", "팀 ", "드라이브 ", "인연 "} do marks["【" .. pre .. head .. "】"] = kind end
  end
  marks["【トラップアイコン】"] = ABILITY_TRAP
  marks["《トラップアイコン》"] = ABILITY_TRAP
  marks["【트랩 아이콘】"], marks["《트랩 아이콘》"] = ABILITY_TRAP, ABILITY_TRAP
  marks["【라이드】"], marks["【데코레】"], marks["【하모니】"] = ABILITY_IGNITION, ABILITY_IGNITION, ABILITY_AUTO
  marks["【ライド】"], marks["【デコレ】"] = ABILITY_IGNITION, ABILITY_IGNITION
  marks["【ハーモニー】"] = ABILITY_AUTO  -- 장에 나왔을 때의 능력이지만 【出】은 아니다(용어집: ハーモニー)
  local function mark(text)
    -- 【レイヤー】(한국어 텍스트는 【레이어】): 《レイヤーアイコン》 뒤의 표시가 그 능력의 분류
    if text:sub(1, #"【レイヤー】") == "【レイヤー】" or text:sub(1, #"【레이어】") == "【레이어】" then
      local _, i = text:find("\n《レイヤーアイコン》", 1, true)
      if not i then _, i = text:find("\n《레이어 아이콘》", 1, true) end
      if i then text = text:sub(i + 1) end
    end
    if text:sub(1, #"《トラップアイコン》") == "《トラップアイコン》" or text:sub(1, #"《트랩 아이콘》") == "《트랩 아이콘》" then return ABILITY_TRAP end
    local _, e = text:find("】", 1, true)
    return e and marks[text:sub(1, e)]
  end
  local n = 0
  for _, cid in ipairs(t:script_cids()) do
    do
      local c = t:put(cid, 0, "exclude")
      for _, a in ipairs(t:abilities(c)) do
        local text = a.desc % 32 >= 16 and a.desc % 32 < 31 and t:desc_text(a.desc) or ""
        local want = mark(text)
        -- 「【出】／【起】」(WX16-002 FAQ 5): 두 능력으로 등록되므로 어느 쪽이든
        local _, sep = text:find("】／", 1, true)
        local alt = sep and mark(text:sub(sep + 1))
        if want then
          n = n + 1
          t:expect(a.type == want or a.type == alt, ("c%d: %s (분류 %d)"):format(cid, text:sub(1, 60), a.type))
        elseif a.desc ~= 0 and a.type ~= 0 then
          t:expect(a.type == ABILITY_USE, ("c%d: 표시가 없는 문장인데 분류 %d: %s"):format(cid, a.type, text:sub(1, 60)))
        end
      end
    end
  end
  t:expect(n > 100, "검사한 능력 " .. n)
end)

-- 한 카드에 【自】(어택)·【出】·【起】·【常】을 다 넣고 분류 하나씩 막는다
local ALL = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetRange(LOCATION_SZONE)
  e3:SetOperation(function(e,tp) end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_SINGLE)
  e4:SetCode(EFFECT_UPDATE_POWER)
  e4:SetRange(LOCATION_SZONE)
  e4:SetValue(1000)
  c:RegisterEffect(e4)
end
]]

case("능력 분류: 막힌 분류만 쓸 수 없다", "설계: 능력 분류", function(t)
  for _, kind in ipairs{0, ABILITY_AUTO, ABILITY_ON_PLAY, ABILITY_IGNITION, ABILITY_CONTINUOUS} do
    t:lrig(1, 3, 9, {"タマ"})
    t:signi(100, 5000)
    t:signi(300, 1000)
    t:script(300, ALL)
    t:start()
    t:fill(100, 0, "main_deck", 10)
    t:fill(100, 1, "main_deck", 10)
    t:fill(100, 1, "life_cloth", 3)
    t:put(1, 0, "lrig_center")
    local h = t:put(300, 0, "hand")
    if kind ~= 0 then t:field(819, kind, 0, LOCATION_SZONE, 0, 0) end
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:answer(t:action(ACT_PLAY, h, "signi_left")))
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:count(0, "ena") == (kind == ABILITY_ON_PLAY and 0 or 1), "【出】 " .. kind)
    t:expect((t:action(ACT_ABILITY, h) == nil) == (kind == ABILITY_IGNITION), "【起】 " .. kind)
    t:expect(t:power(h) == (kind == ABILITY_CONTINUOUS and 1000 or 2000), "【常】 " .. kind)
    t:expect(t:wait(HINT_ATTACK_SIGNI))
    t:expect(t:answer(h))
    t:wait(HINT_ATTACK_LRIG)
    t:expect(t:count(0, "hand") == (kind == ABILITY_AUTO and 0 or 1), "【自】 " .. kind)
  end
end)
