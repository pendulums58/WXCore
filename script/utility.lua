-- 공용 헬퍼. 코어가 카드 스크립트보다 먼저 읽는다.
-- 같은 판정이 카드 3장 이상에 나오면 여기로 뽑는다(CLAUDE.md: 카드 스크립트 규칙).
aux = aux or {}

-- ── 효과 설명 번호(설계: 효과 설명 문자열) ──
-- desc = cid × 32 + slot. slot 0~15 = str(모드·안내), 16~30 = 능력 줄 0~14, 31 = 라이프 버스트
-- e:SetDescription(aux.Ability(id,0)) / Duel.SelectOption(tp, aux.Stringid(id,0), aux.Stringid(id,1))
function aux.Stringid(id, n) return id * 32 + n end

-- 여러 카드가 같이 쓰는 선택지(tools/strings.json의 _common, 순서가 번호. build_db가 예약 cid 999990부터 16개씩 넣는다).
-- 예: Duel.SelectOption(tp, x, aux.STR.TO_HAND, aux.STR.TO_FIELD)
aux.SYS_STRING_CID = 999990
function aux.SysString(n) return (aux.SYS_STRING_CID + n // 16) * 32 + n % 16 end
aux.STR = {}
for i, key in ipairs{"TO_HAND", "TO_FIELD", "TO_ENA", "DRAW1", "ENA_CHARGE1", "WHITE", "RED", "BLUE", "GREEN", "BLACK",
                      "YOU", "OPPONENT", "DISCARD1", "OPP_DISCARD1", "PAY_C",
                      "FEZONE_WHITE", "FEZONE_RED", "FEZONE_BLUE", "FEZONE_GREEN", "FEZONE_BLACK", "SHINSEITAI",
                      "SIGNI_BARRIER", "LRIG_BARRIER",
                      "DRAW2", "DRAW3", "ENA_CHARGE2", "ENA_CHARGE3", "DRAW", "ENA_CHARGE",
                      "TO_TRASH", "DECK_TOP", "DECK_BOTTOM", "UP", "DOWN", "BANISH",
                      "USE_FREE", "ASSASSIN", "DOUBLE_CRUSH", "DISCARD2", "DISCARD_COLORLESS", "DISCARD_SUIJU",
                      "DISCARD_GUARD", "DISCARD_TRICK2", "PAY_UU", "PAY_CCCC", "NOT", "REVEAL_HAND",
                      "SELF_TO_TRASH", "SIGNI", "SPELL", "HAS_TRAP", "NO_TRAP", "PUT_VIRUS",
                      "REMOVE_VIRUS"} do  -- 21·22는 코어도 쓴다(데미지를 막을 것 고르기, engine.cpp sys_string)
  aux.STR[key] = aux.SysString(i - 1)
end

-- 【使用条件】에 【チーム】·【ドリームチーム】이 있는 피스(카드 텍스트에서 뽑은 cid. 「【チーム】を持つピース」, WXDi-P05-006)
aux.TEAM_PIECES = {}
for _, cid in ipairs{309,310,313,321,323,324,327,3906,4119,4420,4482,4484,4552,4553,4554,4555,4705,4722,4761,4812,5120,5199,5264,5265,5333,5334,5410,5411,5462,5463,5464,5516,5517,5518,5519,5573,5574,5575,5628,5629,5630,5694,5695,5696,5782,5783,5784,5785,5866,5867,5868,5956,5958} do aux.TEAM_PIECES[cid] = true end


-- 「【ドリームチーム】合計３種類以上の色を持つ」: 내 루리그 3체가 가진 색의 종류 수
function aux.DreamColors(tp)
  local bits=0
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do bits=bits|x:GetColor() end
  local n=0
  for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
  return n
end

-- 「このゲームの間、あなたのセンタールリグは以下の能力を得る」([の間] 그로우해도 새 센터 루리그가 얻는다)
function aux.GameCenterGrant(e,tp,g)
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GRANT)
  e1:SetTargetRange(LOCATION_LRIG,0)
  e1:SetTarget(function(e2,x) return true end)
  e1:SetLabelObject(g)
  Duel.RegisterEffect(e1,tp)
end
function aux.Ability(id, n) return id * 32 + 16 + n end
function aux.LifeBurst(id) return id * 32 + 31 end

-- ── 파워 ──

-- 「ターン終了時まで、それのパワーを＋N/－Nする」: tc에 턴 종료 시까지 파워 v. 대상 고정([まで]). 만든 효과를 돌려준다
function aux.AddPower(e, tc, v)
  -- 「…－される場合、代わりに２倍」(EFFECT_DOUBLE_MINUS)는 코어가 등록할 때 2배로 한다
  local e1 = Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetValue(v)
  e1:SetReset(RESET_PHASE + PHASE_END)
  tc:RegisterEffect(e1)
  return e1
end

-- 「あなたの場に他の＜X＞のシグニがあるかぎり、このシグニの基本パワーは N になる」: [の間] 【常】.
-- 기본 파워라 다른 ±는 그 위에 더해진다. race는 種族 상수(RACE_*)
function aux.BasePowerWhileClass(c, race, power)
  return aux.BasePower(c, power, function(e)
    return Duel.GetMatchingGroup(aux.ClassFilter(0, race), e:GetHandlerPlayer(), LOCATION_SIGNI, 0, e:GetHandler()):GetCount() > 0
  end)
end

-- 「(…かぎり)このシグニの基本パワーは N になる」: [の間] 【常】. con(e) → bool, 없으면 항상
function aux.BasePower(c, power, con)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_SET_BASE_POWER)
  e1:SetRange(LOCATION_SZONE)
  if con then e1:SetCondition(con) end
  e1:SetValue(power)
  c:RegisterEffect(e1)
  return e1
end

-- ── 레조나(용어집: レゾナ, 出現条件) ──

-- 「【出現条件】《…アイコン》 …をN体あなたの場からトラッシュに置く」. 출현 조건은 코스트도 효과도 아니다.
-- filter(c) → bool: 출현 조건이 될 카드. loc 기본 = 자기 장의 시그니. timing 기본 = TIMING_MAIN
-- 레벨·리미트(출현 조건으로 떠나는 시그니는 빼고 센다)·한정 조건은 코어가 본다
-- 장수가 여러 가지면 min(n은 최대)과 조합 검증 check(g) → bool을 준다.
-- 【出】의 ev = 출현 조건으로 트래시한 시그니의 레벨 합계
function aux.AddResonaProc(c, n, filter, loc, timing, min, check)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_RESONA)
  e1:SetRange(LOCATION_LDECK)
  e1:SetValue(n)
  e1:SetTargetRange(loc or LOCATION_SZONE, 0)
  e1:SetTarget(function(e, x) return filter(x) end)
  e1:SetTiming(timing or TIMING_MAIN)
  if min then e1:SetLabel(min) end
  if check then e1:SetCheck(check) end
  c:RegisterEffect(e1)
  return e1
end

-- 「レゾナではない＜X＞のシグニ」
function aux.NonResonaClass(race)
  return function(x) return x:IsSigni() and not x:IsType(TYPE_RESONA) and x:IsClass(0, race) end
end

-- 효과가 「レゾナ」를 볼 때. tp의 효과면 「あなたの効果１つによってこのシグニを参照する場合、レゾナとしても扱う」(EFFECT_TREAT_RESONA, WX25-P2-052)도
function aux.IsResona(c, tp)
  return c:IsType(TYPE_RESONA) or (tp ~= nil and c:GetControler() == tp and c:HasKeyword(EFFECT_TREAT_RESONA))
end

-- ── 라이즈(용어집: ライズ) ──

-- 「【ライズ】あなたの…のシグニ１体の上に置く」: filter(c) → bool, 밑이 될 자기 시그니. 효과로 낼 때도 이 조건을 채워야 한다
-- count = 밑에 깔 시그니 수(기본 1. 「シグニ２体の上に置く」면 2), check(g) = 그 시그니들의 조합 검증(「レベルの異なる」 등).
-- 2체 이상이면 낼 존의 시그니 말고 나머지를 낼 때 고르고, 모두 한 존에 겹친다(WX16-027 FAQ 1)
-- from = 나머지 소재의 위치(기본 자기 시그니 존. 「トラッシュにある…を重ね」면 LOCATION_TRASH)
function aux.AddRise(c, filter, count, check, from)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_RISE)
  if filter then e1:SetTarget(function(e, x) return filter(x) end) end
  if count and count > 1 then e1:SetValue(count) end
  if check then e1:SetCheck(check) end
  if from then e1:SetTargetRange(from, 0) end
  c:RegisterEffect(e1)
  return e1
end

-- ── 레벨 ──

-- c를 다룰 수 있는 레벨 목록(실제 레벨 포함, 작은 순)
function aux.AnyLevels(c)
  local mask, out = c:GetAnyLevels(), {}
  for lv = 0, 31 do if mask & (1 << lv) ~= 0 then out[#out + 1] = lv end end
  return out
end

-- 덱·패·트래시의 카드 c의 레벨을 효과가 참조할 때: 보통은 그 레벨, EFFECT_ANY_LEVEL이면 tp가 고른다(효과 하나에 하나)
function aux.RefLevel(tp, c)
  local lv = c:GetLevel()
  if c:GetOwner() ~= tp then return lv end
  local alt = {}
  for _, v in ipairs(aux.AnyLevels(c)) do if v ~= lv then alt[#alt + 1] = v end end
  if #alt == 0 then return lv end
  local all = aux.AnyLevels(c)
  -- 이어진 범위면 그 안에서 고른다. 실제 레벨이 떨어져 있으면 먼저 바꿀지 묻는다
  if all[#all] - all[1] + 1 == #all then return Duel.AnnounceNumber(tp, all[1], all[#all]) end
  if not Duel.SelectYesNo(tp) then return lv end
  if #alt == 1 then return alt[1] end
  return Duel.AnnounceNumber(tp, alt[1], alt[#alt])
end

-- 「あなたの場にある他のシグニが持つ色が合計Ｎ種類」: h를 뺀 tp의 시그니 색 가짓수. 무색은 세지 않고, 두 색을 가진 시그니는 혼자 2가지(WXK11-051 FAQ 1·2)
function aux.OtherColorCount(h, tp)
  local bits = 0
  for x in Duel.GetMatchingGroup(Card.IsSigni, tp, LOCATION_SZONE, 0, h):Iter() do bits = bits | x:GetColor() end
  local n = 0
  for _, col in ipairs{COLOR_WHITE, COLOR_RED, COLOR_BLUE, COLOR_GREEN, COLOR_BLACK} do if bits & col ~= 0 then n = n + 1 end end
  return n
end

-- 「それぞれレベルの異なる」: 레벨이 모두 다른가. EFFECT_ANY_LEVEL이 걸린 카드는 1~4 가운데 남는 레벨로 칠 수 있다
function aux.DistinctLevels(g)
  local used, free = {}, {}
  for x in g:Iter() do
    if #aux.AnyLevels(x) > 1 then
      free[#free + 1] = aux.AnyLevels(x)
    elseif used[x:GetLevel()] then
      return false
    else
      used[x:GetLevel()] = true
    end
  end
  local function try(i)
    if i > #free then return true end
    for _, lv in ipairs(free[i]) do
      if not used[lv] then
        used[lv] = true
        if try(i + 1) then return true end
        used[lv] = nil
      end
    end
    return false
  end
  return try(1)
end

-- ── 英知 ──

aux.eichi_always = {}  -- [tp] = 턴 번호: 어택 페이즈 동안 【英知】 조건 무시(WXEX1-18)

-- 【英知】 조건이 레벨을 볼 때 다른 값으로 다루는 카드: [cid] = function(x, atk) → lo, hi(nil이면 실제 레벨)
aux.eichi_level = {
  -- 「アタックフェイズの間…レベル０～４」(WXEX1-62)
  [6160] = function(x, atk) if atk then return 0, 4 end end,
  -- 「レベルは１であり２であり３であるとして扱う」(WX20-044)
  [3133] = function(x, atk) return 1, 3 end,
  -- 「アタックフェイズの間…レベルは１～９」(WX21-029)
  [3192] = function(x, atk) if atk then return 1, 9 end end,
}
local eichi_cons = setmetatable({}, {__mode = "k"})
-- 「英知=N」: 자기 장의 ＜英知＞ 시그니 레벨 합계가 꼭 n인 동안 유효. e:SetCondition(aux.EichiCon(7))
-- SetCondition에 그대로 넘기면 그 효과는 【英知】 능력(EFFECT_FLAG_EICHI)이 된다. 함수로 감싸면 SetProperty를 직접
function aux.EichiCon(n)
  local f = function(e)
    local tp = e:GetHandlerPlayer()
    if aux.eichi_always[tp] == Duel.GetTurnCount() and Duel.GetPhase() == PHASE_ATTACK then return true end
    local lo, hi = 0, 0
    local atk = Duel.GetPhase() == PHASE_ATTACK
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0, RACE_EICHI), tp, LOCATION_SZONE, 0, nil):Iter() do
      local alt = aux.eichi_level[x:GetCode()]
      local a, b
      if alt and x:HasAbility() then a, b = alt(x, atk) end
      if not a then a = x:GetLevel(); b = a end
      lo = lo + a
      hi = hi + b
    end
    return n >= lo and n <= hi
  end
  eichi_cons[f] = true
  return f
end
local raw_set_condition = Effect.SetCondition
function Effect.SetCondition(e, f)
  if eichi_cons[f] then e:SetProperty(e:GetProperty() | EFFECT_FLAG_EICHI) end
  return raw_set_condition(e, f)
end

-- ── 비트(용어집: ビート) ──

-- 《ビートアイコン》［…］: 내 【ビート】가 조건을 채우는 동안 유효. f(g) → bool. e:SetCondition(aux.BeatCon(function(g) return g:GetCount()<=4 end))
function aux.BeatCon(f)
  return function(e)
    return f(Duel.GetMatchingGroup(nil, e:GetHandlerPlayer(), LOCATION_BEAT, 0, nil))
  end
end

-- ［レベル１～４が各１枚以上］
function aux.BeatLevels(g)
  for lv = 1, 4 do
    if g:Filter(function(x) return x:IsSigni() and x:GetLevel() == lv end, nil):GetCount() == 0 then return false end
  end
  return true
end

-- ── 라이드(용어집: ライド, ドライブ状態) ──

-- 【ライド】: 《赤×0》·턴 1회. 이 루리그가 ドライブ状態가 아닐 때 자기 ＜乗機＞ 시그니 1체를 대상으로 하여 턴 종료 시까지 탄다.
-- 【ドライブ常】·【ドライブ自】는 SetCondition에서 e:GetHandler():IsDrive()
function aux.AddRide(c, desc)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(desc)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  -- 어택 페이즈에는 EFFECT_RIDE_TIMING(WXK03-059)이 있을 때만
  e1:SetTiming(TIMING_MAIN + TIMING_ATTACK)
  e1:SetCondition(function(e)
    return not e:GetHandler():IsDrive() and (Duel.GetPhase() ~= PHASE_ATTACK or Duel.IsPlayerAffected(e:GetHandlerPlayer(), EFFECT_RIDE_TIMING))
  end)
  e1:SetTarget(function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return true end
    Duel.SelectTarget(tp, aux.ClassFilter(0, RACE_JOUKI), tp, LOCATION_SZONE, 0, 1, 1, nil)
  end)
  e1:SetOperation(function(e, tp)
    local tc = Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Ride(tc) end
  end)
  c:RegisterEffect(e1)
  return e1
end

-- ── 악세(용어집: アクセ) ──

-- 《アクセアイコン》 「【起】(코스트)：あなたのシグニ１体を対象とし、このカードをエナゾーンからそれの【アクセ】にする。」
-- desc = aux.Ability(id,n). cost가 없으면 《緑×0》. 자신을 에나 코스트로 내면 붙일 수 없다(WD18-013 FAQ 2)
function aux.AddAcce(c, desc, cost)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_ACCE)
  c:RegisterEffect(e1)
  local e2 = Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(desc)
  e2:SetRange(LOCATION_ENA)
  if cost then e2:SetEnaCost(cost) end
  -- 붙일 시그니는 선언할 때 고른다: 「このシグニにアクセするための…コストは《緑×1》減る」(WX16-044)가 그 시그니에 따라 코스트를 바꾼다
  local function can(x) return x:IsSigni() and x:CanAcce() end
  e2:SetDeclare(function(e, tp) Duel.SelectTarget(tp, can, tp, LOCATION_SZONE, 0, 1, 1, nil) end)
  local function down(base) return (base:gsub("{G}", "", 1)) end
  aux.SetCostBy(e2, function(e, tp, base)
    local tc = Duel.GetFirstTarget()
    return tc and tc:HasKeyword(EFFECT_ACCE_COST_DOWN) and down(base) or base
  end)
  e2:SetMinCost(function(e, tp, base)
    local cheap = Duel.GetMatchingGroup(function(x) return can(x) and x:HasKeyword(EFFECT_ACCE_COST_DOWN) end, tp, LOCATION_SZONE, 0, nil):GetCount() > 0
    return cheap and down(base) or base
  end)
  e2:SetOperation(function(e, tp)
    local tc, h = Duel.GetFirstTarget(), e:GetHandler()
    if tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_ENA) then Duel.Acce(h, tc) end
  end)
  c:RegisterEffect(e2)
  return e2
end

-- ── 치어(용어집: チアゾーン) ──

-- 「【出】(코스트)：このシグニをチアガールにする。」: desc = aux.Ability(id,n), cost = "{W}" 등.
-- 시그니 존에서 빈 치어 존으로 옮긴다(장을 떠나지 않는다). 치어 존이 차 있으면 아무 일도 없다
function aux.AddCheer(c, desc, cost)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE + EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(desc)
  e1:SetCode(EVENT_ON_PLAY)
  if cost then e1:SetEnaCost(cost) end
  e1:SetOperation(function(e)
    local h = e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) then Duel.Cheer(h) end
  end)
  c:RegisterEffect(e1)
  return e1
end

-- 【デコレ】: 《青×0》·턴 1회. 자기 ＜調理＞ 시그니 1체를 대상으로 하여 패의 ＜調理＞ 시그니 1장을 그 【アクセ】로(패는 비공개라 안 해도 된다)
function aux.AddDecore(c, desc)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(desc)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetTarget(function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return true end
    Duel.SelectTarget(tp, aux.ClassFilter(0, RACE_CHOURI), tp, LOCATION_SZONE, 0, 1, 1, nil)
  end)
  e1:SetOperation(function(e, tp)
    local tc = Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not tc:CanAcce() then return end
    local ac = Duel.SelectCards(tp, Duel.GetMatchingGroup(aux.ClassFilter(0, RACE_CHOURI), tp, LOCATION_HAND, 0, nil), 0, 1):GetFirst()
    if ac then Duel.Acce(ac, tc) end
  end)
  c:RegisterEffect(e1)
  return e1
end

-- 【ハーモニー】: 장에 나왔을 때 조건에 맞는 업 상태의 자기 루리그 n체를 다운하지 않으면 이 시그니를 다운한다.
-- 【出】이 아니라 「【出】能力は発動しない」로 나와도 발동하고, 능력이라 능력을 잃고 나오면 발동하지 않는다(용어집: ハーモニー, WXDi-P03-034 FAQ).
-- filter(lrig) → bool(없으면 아무 루리그). 루리그가 있어도 이 시그니를 다운할 수 있다
aux.HARMONY = {}  -- 【ハーモニー】를 가진 카드(cid → true. 「【　　】アイコンを持たない」, WXDi-P07-041)
-- 《リコレクトアイコン》を持つ 아츠(「《リコレクトアイコン》を持たない…アーツ」, SPDi43-14). 카드 텍스트에 「《リコレクトアイコン》［」가 있는 아츠의 cid.
-- 리콜렉트 아츠가 든 팩을 넣으면 여기에 더한다
aux.RECOLLECT = {}
for _, cid in ipairs{3272, 3285, 3301, 3316, 3332, 3345, 3347, 3349, 3351, 3353, 3424, 3426, 3428, 3430, 3432, 3504, 3506, 3508, 3510, 3512,
  3692, 3715, 3716, 3717, 3718, 3719, 3720, 3721, 3722, 3873, 3875, 3877, 3879, 3881, 3977, 3979, 3981, 3983, 3985, 4082, 4084, 4086, 4088,
  4090, 4173, 4174, 4175, 4176, 4177, 4178, 4179, 4180, 4181, 4182, 4276, 4278, 4280, 4282, 4284, 4381, 4383, 4385, 4387, 4389} do
  aux.RECOLLECT[cid] = true
end
function aux.AddHarmony(c, desc, n, filter)
  aux.HARMONY[c:GetOriginalCode()] = true
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE + EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(desc)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetAbilityType(ABILITY_AUTO)
  e1:SetOperation(function(e, tp)
    local h = e:GetHandler()
    -- 「能力を持たないシグニとして場に出す」(WXDi-P03-034)는 나온 직후 능력을 잃는다: 발동하지 않는다(FAQ 1)
    if h:IsLocation(LOCATION_SIGNI) and not h:HasAbility() then return end
    local g = Duel.GetMatchingGroup(function(x) return x:IsUp() and (not filter or filter(x)) end, tp, LOCATION_LRIG + LOCATION_ASSIST, 0, nil)
    if g:GetCount() >= n and Duel.SelectYesNo(tp, h, desc) then
      Duel.Down(Duel.SelectCards(tp, g, n, n), REASON_EFFECT)
    elseif h:IsLocation(LOCATION_SIGNI) then
      Duel.Down(h, REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  return e1
end

-- 「このカードを使用する際、使用コストとして追加でエクシードＮを支払ってもよい」: 코스트 단계에서 묻고 낸다(효과를 처리하기 전, WXDi-P03-005 FAQ 1).
-- e:SetCost(aux.ExceedOption(4)). 냈으면 e:GetLabel()==1
function aux.ExceedOption(n)
  return function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return true end
    e:SetLabel(0)
    local g = Group.CreateGroup()
    for l in Duel.GetMatchingGroup(nil, tp, LOCATION_LRIG + LOCATION_ASSIST, 0, nil):Iter() do g:Merge(l:GetUnderGroup()) end
    if g:GetCount() < n or not Duel.SelectYesNo(tp, e:GetHandler(), e:GetDescription()) then return end
    if Duel.SendToLrigTrash(Duel.SelectCards(tp, g, n, n), REASON_COST + REASON_EXCEED) == n then e:SetLabel(1) end
  end
end

-- 「カード名に《X》を含む」는 c:IsSetCard(SET_X)(카드 데이터의 카드군 코드, tools/setcodes.json)
-- 「場以外のあなたの領域」: 메인 덱·라이프·루리그 덱·패·트래시·루리그 트래시·에나·체크·제외
aux.LOCATION_NONFIELD = LOCATION_MDECK + LOCATION_LIFE + LOCATION_LDECK + LOCATION_HAND + LOCATION_TRASH + LOCATION_LTRASH +
  LOCATION_ENA + LOCATION_CHECK + LOCATION_EXCLUDE

-- 「対戦相手の効果によって…に移動しない」: EFFECT_NO_MOVE. to = 막을 목적지(LOCATION_*, 0이면 다른 영역 전부)
function aux.NoMoveByOpp(c, desc, range, to, filter, cond, extra)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  if desc then e1:SetDescription(desc) end
  e1:SetCode(EFFECT_NO_MOVE)
  e1:SetTargetRange(range, 0)
  if filter then e1:SetTarget(function(e, x) return filter(x) end) end
  if cond then e1:SetCondition(cond) end
  e1:SetValue(function(e, x, to_loc, reason, rp)
    return reason & REASON_EFFECT ~= 0 and rp ~= e:GetHandlerPlayer() and (to == 0 or to_loc & to ~= 0) and (not extra or extra(e, x, to_loc, reason, rp))
  end)
  return e1
end

-- 《サーバント　ＺＥＲＯ》(레벨 1, ＜精元＞, 파워 1000, 무색, 능력 없음). 「…を《サーバント　ＺＥＲＯ》にする」는 이 카드가 된다(Duel.BecomeCopy·EFFECT_COPY)
aux.SERVANT_ZERO = 5409

-- p의 센터 루리그가 가진 색(없으면 0)
function aux.CenterColor(p)
  local lc = Duel.GetMatchingGroup(nil, p, LOCATION_LRIG, 0, nil):GetFirst()
  return lc and lc:GetColor() or 0
end

-- 【レイヤー】: 《レイヤーアイコン》 능력을 주는 효과에 e:SetProperty(aux.LayerProp(n))(n = 그 카드 안의 번호, 1부터)
function aux.LayerProp(n) return EFFECT_FLAG_LAYER | ((n or 1) << 8) end
-- 「【レイヤー】を持つシグニ」
function aux.HasLayer(c) return c:IsSigni() and #c:GetLayerIndices() > 0 end
-- 「それの《レイヤーアイコン》能力１つ」: src의 레이어 번호 하나를 고른다(둘 이상이면 src의 Stringid 0, 1, …로 묻는다)
function aux.SelectLayer(tp, src)
  local list = src:GetLayerIndices()
  if #list <= 1 then return list[1] or 0 end
  local descs = {}
  for i = 1, #list do descs[i] = aux.Stringid(src:GetCode(), i - 1) end
  return list[Duel.SelectOption(tp, src, table.unpack(descs)) + 1]
end
-- 덱 위에서 정해진 장수를 공개할 때의 장수. 「代わりに１枚多く公開してもよい」(WX06-033)가 걸려 있으면 물어본다
-- 「(p의)デッキの上からカードをＮ枚公開する」·「デッキの一番上を公開する」: 덱 위 n장을 그룹으로 공개해 돌려준다.
-- 자기 덱(p == tp)이면 《反復する独自性　グリッド》(WX06-033)의 +1이 붙는다. 공개한 카드는 그룹으로 처리한다(「それ」가 둘이면 각각, FAQ 4)
function aux.RevealTop(tp, n, p)
  p = p or tp
  local g = Duel.GetDecktopGroup(p, p == tp and aux.RevealCount(tp, n) or n)
  if g:GetCount() > 0 then Duel.RevealCards(g) end
  return g
end

function aux.RevealCount(tp, n)
  if Duel.IsPlayerAffected(tp, EFFECT_REVEAL_PLUS) and Duel.SelectYesNo(tp) then return n + 1 end
  return n
end

-- 「…が３体あり、それらが共通するクラスを持つ」: g의 모든 카드가 함께 가진 클래스가 있는가
function aux.ShareClass(g)
  local common
  for x in g:Iter() do
    local set = {}
    for _, k in ipairs(x:GetClasses()) do set[k] = true end
    if common then
      for k in pairs(common) do if not set[k] then common[k] = nil end end
    else
      common = set
    end
  end
  return common ~= nil and next(common) ~= nil
end


-- ── ディソナ ──

-- 「あなたの場にあるすべてのシグニが《ディソナアイコン》の場合」: 1체 이상 있고 모두(WXDi-P12-009 FAQ 2)
function aux.AllDissona(tp)
  local g = Duel.GetMatchingGroup(Card.IsSigni, tp, LOCATION_SIGNI, 0, nil)
  return g:GetCount() > 0 and g:Filter(function(x) return not x:IsSetCard(SET_DISSONA) end, nil):GetCount() == 0
end

-- 《ディソナアイコン》 카드 필터(aux.EnaTrashCost(2, aux.IsDissona) 등)
function aux.IsDissona(c) return c:IsSetCard(SET_DISSONA) end

-- ── 크로스(용어집: クロス条件) ──

-- 「《クロスアイコン》《X》の右／左」: cid = 짝(동명이 갈리면 대표 cid), side = CROSS_RIGHT/CROSS_LEFT. 여러 번 부르면 「か」
function aux.AddCross(c, cid, side)
  local e1 = Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_CROSS)
  e1:SetValue(cid)
  e1:SetLabel(side)
  c:RegisterEffect(e1)
  return e1
end

-- ── 코스트 ──

-- 사용(그로우) 코스트를 f(e,tp,base) → 코스트 문자열로 정한다. base = 다른 카드의 감소까지 뺀 코스트.
-- f는 무엇이든 볼 수 있다(장·패·트래시·에나·턴). 카드를 고르거나 버리며 정하는 것은 SetMinCost·SetDeclare를 직접 쓴다
-- 모드를 고르는 SetDeclare와 같이 써도 된다(순서 무관): 모드를 먼저 고르고 그다음 코스트를 정한다
local declare_of = setmetatable({}, {__mode = "k"})
local cost_of = setmetatable({}, {__mode = "k"})
local raw_set_declare = Effect.SetDeclare
local function set_declare(e)
  local d, f = declare_of[e], cost_of[e]
  if not f then return raw_set_declare(e, d) end
  raw_set_declare(e, function(e, tp)
    if d then d(e, tp) end
    Duel.SetUseCost(f(e, tp, Duel.GetUseCost()))
  end)
end
function Effect.SetDeclare(e, d)
  declare_of[e] = d
  set_declare(e)
end
function aux.SetCostBy(e, f)
  e:SetMinCost(f)
  cost_of[e] = f
  set_declare(e)
end

-- 「このカードの基本コストは…になる」: f(e,tp) → 새 기본 코스트(바뀌지 않으면 nil). 다른 효과의 감소·増える는 그 뒤에 적용한다(WX03-005 FAQ 1)
function aux.SetBaseCostBy(e, f)
  aux.SetCostBy(e, function(e2, tp, base)
    local b = f(e2, tp)
    return b and Duel.ModifyCost(e2:GetHandler(), b, tp) or base
  end)
end

-- 「《ダウン》」: 업 상태의 자신을 다운한다. e:SetCost(aux.SelfDownCost)
function aux.SelfDownCost(e, tp, eg, ep, ev, re, r, rp, chk)
  local h = e:GetHandler()
  if chk == 0 then
    if e:IsAbilityType(ABILITY_IGNITION) and h:HasKeyword(EFFECT_NO_SELF_DOWN_COST) then return false end
    return h:IsUp()
  end
  Duel.Down(h, REASON_COST)
end

-- 「手札を(…を)N枚捨てる」 코스트. e:SetCost(aux.DiscardCost(1,filter)). filter(c)는 없어도 된다
function aux.DiscardCost(n, filter)
  return function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return Duel.GetMatchingGroup(filter, tp, LOCATION_HAND, 0, nil):GetCount() >= n end
    Duel.SendToTrash(Duel.SelectDiscard(tp, n, n, filter), REASON_COST + REASON_DISCARD)
  end
end

-- 「エナゾーンから(…の)カードN枚をトラッシュに置く」 코스트. e:SetCost(aux.EnaTrashCost(2,filter)). filter(c)는 없어도 된다
function aux.EnaTrashCost(n, filter)
  return function(e, tp, eg, ep, ev, re, r, rp, chk)
    local g = Duel.GetMatchingGroup(filter, tp, LOCATION_ENA, 0, nil)
    if chk == 0 then return g:GetCount() >= n end
    Duel.SendToTrash(Duel.SelectCards(tp, g, n, n), REASON_COST)
  end
end

-- 「このアーツを使用する際、あなたのルリグデッキから＜色＞のアーツ１枚をルリグトラッシュに置いてもよい。
--  そうした場合、このアーツの使用コストは《色×3》減る」(WX24-P2 ウィッシュ): e에 SetMinCost·SetDeclare·SetCost를 건다.
-- col = COLOR_*(nil이면 색을 가리지 않는다: WX25-P2 「アーツ１枚を…《無×3》減る」), sym = 줄일 기호("{W}{W}{W}"). 원래 코스트를 낼 수 없으면 묻지 않고 놓는다
function aux.ArtsDiscount(e, col, sym)
  local art = nil
  local function arts(e1, tp)
    local h = e1:GetHandler()
    return Duel.GetMatchingGroup(function(x) return x ~= h and x:IsType(TYPE_ARTS) and (not col or x:IsColor(col)) end, tp, LOCATION_LDECK, 0, nil)
  end
  e:SetMinCost(function(e1, tp, base) return arts(e1, tp):GetCount() > 0 and Duel.ReduceCost(base, sym, 1) or base end)
  e:SetDeclare(function(e1, tp)
    art = nil
    local base, g = Duel.GetUseCost(), arts(e1, tp)
    if g:GetCount() > 0 and (not Duel.CanPayEna(tp, base) or Duel.SelectYesNo(tp)) then
      art = Duel.SelectCards(tp, g, 1, 1):GetFirst()
      Duel.SetUseCost(Duel.ReduceCost(base, sym, 1))
    end
  end)
  e:SetCost(function(e1, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return true end
    if art then Duel.SendToLrigTrash(art, REASON_COST) end
  end)
end

-- 처리 중의 「（追加で）エクシードＮを支払ってもよい。そうした場合」(WX25-P3 ディストラクト 등): 내 루리그(센터·어시스트) 아래 카드가 N장 이상이면 묻고,
-- 고른 N장을 루리그 트래시에(엑시드 코스트로). 냈으면 true
function aux.PayExceed(tp, n)
  local under = Group.CreateGroup()
  for l in Duel.GetMatchingGroup(nil, tp, LOCATION_LRIG + LOCATION_ASSIST, 0, nil):Iter() do under:Merge(l:GetUnderGroup()) end
  if under:GetCount() < n or not Duel.SelectYesNo(tp) then return false end
  Duel.SendToLrigTrash(Duel.SelectCards(tp, under, n, n), REASON_COST + REASON_EXCEED)
  return true
end

-- ── 【みこみこ親衛隊】 ──
-- 플레이어가 얻는 표식. 하나마다 「【自】：あなたのターン終了時、あなたは手札を１枚捨てる。そうした場合、これを取り除く。」(그 플레이어의 능력, 여럿이면 따로. WXDi-P12-050 FAQ 2).
-- 「取り除いてもよい」는 aux.RemoveShinseitai, 개수는 aux.ShinseitaiCount(WX25-P3-058)
aux.SHINSEITAI = aux.SHINSEITAI or {[0] = {}, [1] = {}}
function aux.GainShinseitai(e, p)
  local mark = {gone = false}
  table.insert(aux.SHINSEITAI[p], mark)
  local g = Effect.CreateEffect(e:GetHandler())
  g:SetType(EFFECT_TYPE_FIELD + EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.STR.SHINSEITAI)
  g:SetCode(EVENT_TURN_END)
  g:SetCondition(function(e2, q) return not mark.gone and Duel.GetTurnPlayer() == q end)
  g:SetOperation(function(e2, q) if not mark.gone and aux.Discard(q, 1) > 0 then mark.gone = true end end)
  g:SetOwnerPlayer(p)
  Duel.RegisterEffect(g, p)
end
function aux.ShinseitaiCount(p)
  local n = 0
  for _, m in ipairs(aux.SHINSEITAI[p]) do if not m.gone then n = n + 1 end end
  return n
end
function aux.RemoveShinseitai(p, n)
  for _, m in ipairs(aux.SHINSEITAI[p]) do
    if n <= 0 then break end
    if not m.gone then m.gone = true n = n - 1 end
  end
end

-- ── 【絆】 ──
-- 「好きな生徒１人との絆を獲得する」: 카드명 하나를 선언한다(2025-04-26 변경, 용어집: 絆). 공개, 잃지 않는다, 여럿 가질 수 있다.
-- 그 카드명의 카드는 【絆常】【絆自】【絆起】【絆出】이 유효(【絆出】은 장에 나올 때 絆이 있어야 한다, WX25-CP1 룰 가이드).
-- 후보는 【絆】 능력을 가진 생도 카드명(능력이 없는 이름을 선언해도 아무 일도 없다)
aux.BOND_NAMES = {
  -- WX25-CP1 루리그
  3726, 3730, 3734, 3738,
  -- WX25-CP1 시그니
  3747, 3748, 3749, 3750, 3751, 3752, 3753, 3754, 3755, 3756, 3757, 3758, 3759, 3760, 3761, 3762, 3763, 3764, 3765, 3766,
  3767, 3768, 3769, 3770, 3771, 3772, 3773, 3774, 3775, 3776, 3777, 3778, 3779, 3780, 3781, 3782, 3783, 3784, 3785, 3786,
  3787, 3788, 3789, 3790, 3791, 3792, 3793, 3794, 3795, 3796, 3797, 3798, 3799, 3800, 3801, 3802,
  -- WX25-CD1 루리그·시그니
  3686, 3693, 3694, 3695, 3696, 3697, 3698, 3699, 3700, 3701, 3702,
  -- WXDi-CP02 루리그·어시스트
  4558, 4559, 4560, 4561,
  4573, 4574, 4575, 4576, 4580, 4581, 4582, 4583, 4587, 4588, 4589, 4590, 4594, 4595, 4596, 4597,
  -- WXDi-CP02 시그니
  4598, 4599, 4600, 4601, 4602, 4603, 4604, 4605, 4606, 4607, 4608, 4609, 4610, 4611, 4612, 4613, 4614, 4615, 4616, 4617,
  4618, 4619, 4620, 4621, 4622, 4623, 4624, 4625, 4626, 4627, 4628, 4629, 4630, 4631, 4632, 4633, 4634, 4635, 4636, 4637,
  4638, 4639, 4640,
}
function aux.GainBond(tp) return Duel.GainBond(tp, aux.BOND_NAMES) end
-- c가 p가 絆을 얻은 카드명인가
function aux.HasBond(c, p)
  for _, b in ipairs(Duel.GetBonds(p)) do if c:IsCardName(b) then return true end end
  return false
end
-- 【絆…】 능력의 조건: 핸들러의 컨트롤러가 그 카드명의 絆을 가졌을 때만(f가 있으면 그것도). `e:SetCondition(aux.BondCon(f))`
function aux.BondCon(f)
  return function(e, ...)
    local c = e:GetHandler()
    return aux.HasBond(c, c:GetControler()) and (not f or f(e, ...))
  end
end

-- ── コラボライバー ──
-- 「コラボライバーＮ人を呼ぶ」: 「ライバートークン」을 N개 얻는다. 「コラボライバー１人とコラボする」: 그 토큰 1개를 쓴다(게임에서 제외).
-- 플레이어가 가진 개수라 코어의 배리어 칸 2에 둔다(WXDi-CP01-005 FAQ 1)
function aux.CallLiver(tp, n) Duel.GainBarrier(tp, 2, n) end
-- ── 【歌のカケラ】 ──
-- 시그니의 【歌のカケラ】 능력은 그 자체로는 아무것도 하지 않고, 루리그가 「【歌のカケラ】を使用する」로 쓴다. 쓰면 그 루리그의 효과다
-- (【シャドウ（ルリグ）】는 대상으로 할 수 없다. WX26-CP1 룰 가이드). 시그니 스크립트가 aux.AddSong(c, op)로 처리 함수 op(e, tp)를 등록하고,
-- 루리그는 그 함수를 자기 효과 e로 부른다(덱의 카드는 대전 시작 때 스크립트를 읽으니 표가 찬다)
aux.SONG = aux.SONG or {}
function aux.AddSong(c, op) aux.SONG[c:GetOriginalCode()] = op end
function aux.HasSong(c) return aux.SONG[c:GetOriginalCode()] ~= nil end
function aux.UseSong(e, tp, code)
  local f = aux.SONG[code]
  if f then f(e, tp) end
end
-- 「【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。」
function aux.AddSongIgnition(c, desc)
  local e = Effect.CreateEffect(c)
  e:SetType(EFFECT_TYPE_IGNITION)
  e:SetDescription(desc)
  e:SetRange(LOCATION_LRIG)
  e:SetCountLimit(1)
  e:SetCost(function(e2, tp, eg, ep, ev, re, r, rp, chk)
    local g = Duel.GetMatchingGroup(aux.HasSong, tp, LOCATION_ENA, 0, nil)
    if chk == 0 then return g:GetCount() > 0 end
    local x = Duel.SelectCards(tp, g, 1, 1):GetFirst()
    e2:SetLabel(x:GetOriginalCode())
    Duel.SendToTrash(x, REASON_COST)
  end)
  e:SetOperation(function(e2, tp) aux.UseSong(e2, tp, e2:GetLabel()) end)
  c:RegisterEffect(e)
  return e
end

-- 【起】의 코스트 「コラボライバー１人とコラボする」(ena가 있으면 그 에나도. 예: "{C}")
function aux.CollabCost(n, ena)
  n = n or 1
  return function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return Duel.GetBarrier(tp, 2) >= n and (not ena or Duel.CanPayEna(tp, ena)) end
    if ena then Duel.PayEna(tp, ena) end
    Duel.GainBarrier(tp, 2, -n)
  end
end

-- ── 능력 부여 ──

-- 「ターン終了時まで、それは【…】を得る」·「アタックできない」: 카드가 얻는 능력. 대상 고정([まで]). reset 기본 = 턴 종료 시
-- 「…を得たとき」(WXDi-P04-035): 장의 시그니가 키워드를 얻으면(이것으로도, 【常】으로도) 코어가 aux.EVENT_KEYWORD_GAINED + code(eg = 그 시그니, ep = 컨트롤러)
aux.EVENT_KEYWORD_GAINED = EVENT_CUSTOM + 0x4000000
-- ── 놓이는 곳 바꾸기(EFFECT_MOVE_REDIRECT의 value) ──
-- value(e, c, from_loc, to_loc, reason, rp) → 새 위치(그대로면 nil). 자주 쓰는 것
aux.REDIRECT = {
  -- 「バニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる」
  BANISH_TO_TRASH = function(e, c, from, to, r) if r & REASON_BANISH ~= 0 and to == LOCATION_ENA then return LOCATION_TRASH end end,
  -- 「パワーが０以下のシグニがバニッシュされる場合、…トラッシュに」(룰 처리의 바니시)
  ZERO_TO_TRASH = function(e, c, from, to, r) if r & REASON_BANISH ~= 0 and r & REASON_RULE ~= 0 and to == LOCATION_ENA then return LOCATION_TRASH end end,
  -- 「対戦相手のシグニがこのシグニによってバニッシュされる場合、…トラッシュに」: 이 카드에 FIELD로(SetTargetRange(0,LOCATION_SZONE))
  KILL_TO_TRASH = function(e, c, from, to, r)
    if r & REASON_BANISH ~= 0 and to == LOCATION_ENA and Duel.GetBanisher() == e:GetHandler() then return LOCATION_TRASH end
  end,
  -- 「場を離れる場合、代わりにルリグトラッシュに / ゲームから除外される」
  LEAVE_TO_LTRASH = function(e, c, from, to) if from & LOCATION_FIELD ~= 0 and to & LOCATION_FIELD == 0 then return LOCATION_LTRASH end end,
  LEAVE_EXCLUDE = function(e, c, from, to) if from & LOCATION_FIELD ~= 0 and to & LOCATION_FIELD == 0 then return LOCATION_EXCLUDE end end,
  -- 레조나: 「バニッシュされる場合、ルリグデッキに戻る代わりにルリグトラッシュに」
  RESONA_TO_LTRASH = function(e, c, from, to, r) if r & REASON_BANISH ~= 0 then return LOCATION_LTRASH end end,
  -- 「そのカードがチェックゾーンを離れる場合、代わりにトラッシュに置く」
  CHECK_TO_TRASH = function(e, c, from, to) if from & LOCATION_CHECK ~= 0 and to ~= LOCATION_TRASH then return LOCATION_TRASH end end,
}

-- ── 데미지를 막는 조건(EFFECT_NO_DAMAGE의 value) ──
-- value(e, src, by, attack, p): src = 데미지를 주는 카드(없으면 nil), by = 주는 플레이어, attack = 어택에 의한 데미지인가, p = 받는 플레이어
aux.DAMAGE = {
  -- 「対戦相手の効果によってダメージを受けない」(어택·【ランサー】 데미지는 효과가 아니다 SPK01-13 FAQ 3)
  OPP_EFFECT = function(e, src, by, atk, p) return src == nil and by ~= p end,
  -- 「シグニによって / シグニからダメージを受ける場合」(…のシグニ면 SetTarget으로 좁힌다)
  SIGNI = function(e, src) return src ~= nil and src:IsSigni() end,
  -- 「ルリグによってダメージを受けない」: 루리그의 효과 데미지도(WXK03-001 FAQ 11)
  LRIG = function(e, src) return src ~= nil and src:IsType(TYPE_LRIG) end,
  -- 「対戦相手のルリグによってダメージを受ける場合」(WXK01-002)
  OPP_LRIG = function(e, src, by, atk, p) return src ~= nil and by ~= p and src:IsType(TYPE_LRIG) end,
  -- 「対戦相手のルリグはあなたにダメージを与えない」(WX14-003): 루리그 어택
  OPP_LRIG_ATTACK = function(e, src, by, atk, p) return atk and src ~= nil and by ~= p and src:IsType(TYPE_LRIG) end,
}

-- 「ターン終了時まで、それは…の場合、代わりに…に置かれる」: tc에 SINGLE EFFECT_MOVE_REDIRECT를 준다. fn은 aux.REDIRECT의 것 등
function aux.GrantRedirect(e, tc, fn, reset)
  local e1 = Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetValue(fn)
  e1:SetReset(reset or RESET_PHASE + PHASE_END)
  tc:GrantEffect(e1)
  return e1
end

-- 「ターン終了時まで、バニッシュされない / 場から手札に戻らない」: tc에 SINGLE EFFECT_NO_MOVE(값 = NOMOVE_* 또는 함수)를 준다
function aux.GrantNoMove(e, tc, kind, reset)
  local e1 = Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_NO_MOVE)
  e1:SetValue(kind)
  e1:SetReset(reset or RESET_PHASE + PHASE_END)
  tc:GrantEffect(e1)
  return e1
end

function aux.GrantKeyword(e, tc, code, reset)
  local e1 = Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(code)
  e1:SetReset(reset or RESET_PHASE + PHASE_END)
  tc:GrantEffect(e1)
  return e1
end

-- ── 바니시 ──

-- 「バニッシュされる場合、代わりに…」(【チャーム】·EFFECT_BANISH_REPLACE)를 먼저 다 묻고, 남은 것을 같이 바니시한다.
-- 대체한 것도 센다: 「バニッシュする。そうした場合」는 바니시가 다른 행동으로 바뀌어도 뒷부분을 처리한다(WD22-020 FAQ, WD22-011 FAQ 2, WX12-024 FAQ 1)
local banish = Duel.Banish
function Duel.Banish(x)
  local g, n = Group.CreateGroup(), 0
  local function one(c)
    if c:IsLocation(LOCATION_SZONE) and (Duel.ReplaceBanish(c) or aux.LeaveGuard(c, true)) then n = n + 1 else g:AddCard(c) end
  end
  if type(x) == "table" then  -- Group
    for c in x:Iter() do one(c) end
  else
    one(x)
  end
  return n + banish(g)
end

-- 「対戦相手の効果によって場を離れる場合、代わりに…このシグニのパワーを－Nしてもよい」(EFFECT_LEAVE_GUARD, WD23-018).
-- 떠나기 전에 다 물으므로 지키는 시그니도 같이 떠날 수 있다(FAQ 5·7). 대신했으면 true.
-- 대신하는 행동이 파워 －가 아닌 카드는 aux.LEAVE_GUARD_OPS[cid] = function(ge, c) … end (WXEX2-28 등)
aux.LEAVE_GUARD_OPS = aux.LEAVE_GUARD_OPS or {}
-- banish면 바니시에 의한 이동이다. label 1인 대체는 「その移動がバニッシュによるものでないなら」(WX25-P1-056)라 건너뛴다
aux.GUARDING = aux.GUARDING or {}  -- 떠남 대체를 처리하는 중인 카드(그 처리 안의 이동에는 다시 묻지 않는다)
function aux.LeaveGuard(c, banish, r)
  local fid = c:GetFieldID()
  if aux.GUARDING[fid] then return false end
  for _, ge in ipairs(Duel.GetLeaveGuards(c, r)) do
    local h = ge:GetHandler()
    if not (banish and ge:GetLabel() == 1) and Duel.SelectYesNo(h:GetControler(), h, ge:GetDescription()) then
      -- 다른 카드가 준 능력이면 준 카드의 처리(「…を得る」 WX25-P2-071)
      local o = ge:GetOwner()
      local op = (o and aux.LEAVE_GUARD_OPS[o:GetOriginalCode()]) or aux.LEAVE_GUARD_OPS[h:GetOriginalCode()]
      aux.GUARDING[fid] = true
      if op then op(ge, c) else aux.AddPower(ge, h, ge:GetValue()) end  -- [まで] ターン終了時まで
      aux.GUARDING[fid] = nil
      return true
    end
  end
  return false
end

-- 「このシグニが場を離れる場合、代わりに…してもよい」(원인을 가리지 않는다: 효과·코스트·배틀·룰. 사용자 결정 2026-12-14): EFFECT_LEAVE_GUARD label 3.
-- 대신할지 물은 뒤 op(e, c)(c = 떠나려던 시그니). 배틀·룰의 바니시는 바니시는 한 것이고 떠나는 곳만 바뀐다(용어집: ランサー 例２).
-- field면 FIELD 효과(target = 대신하는 시그니 필터), 아니면 이 시그니 자신. con(e)이 있으면 그때만
function aux.AddLeaveReplace(c, desc, op, con, field)
  local e = Effect.CreateEffect(c)
  e:SetType(field and EFFECT_TYPE_FIELD or EFFECT_TYPE_SINGLE)
  e:SetDescription(desc)
  e:SetCode(EFFECT_LEAVE_GUARD)
  e:SetLabel(3)
  if field then
    e:SetRange(field.range)
    e:SetTargetRange(LOCATION_SZONE, 0)
    e:SetTarget(field.target)
  else
    e:SetRange(LOCATION_SZONE)
  end
  if con then e:SetCondition(con) end
  e:SetOperation(function(e2, tp, eg) op(e2, eg:GetFirst()) end)
  c:RegisterEffect(e)
  aux.LEAVE_GUARD_OPS[c:GetOriginalCode()] = op
  return e
end

-- 장에서 옮기는 함수도 같다. 상대의 효과가 아니면(코스트 포함) label 3(「このシグニが場を離れる場合」)만
for _, name in ipairs{"SendToTrash", "SendToHand", "SendToEna", "SendToLife", "Exclude", "SendToDeckBottom", "SendToDeckPosition", "SendToDeckShuffle"} do
  local raw = Duel[name]
  local moves = name:sub(1, 10) ~= "SendToDeck"  -- 두 번째 인자가 이유인 함수
  Duel[name] = function(x, a, ...)
    local r = moves and a or REASON_EFFECT
    if not x then return raw(x, a, ...) end
    local g, n = Group.CreateGroup(), 0
    if type(x) == "table" then
      for c in x:Iter() do if aux.LeaveGuard(c, false, r) then n = n + 1 else g:AddCard(c) end end
    elseif aux.LeaveGuard(x, false, r) then
      n = 1
    end
    if n == 0 then return raw(x, a, ...) end
    if type(x) ~= "table" then return n end
    local r = raw(g, a, ...)
    return type(r) == "number" and r + n or r
  end
end

-- 「対戦相手のパワーN以下のシグニ１体を対象とし」 대상 지정. 파워는 대상으로 고를 때 본다. e:SetTarget(aux.BanishPowerTarget(8000))
-- 「対戦相手のパワーＮ以下のシグニ１体を対象とし、それをバニッシュする」의 Ｎ.
-- 《羅石　オリハルティア》(WX09-027): 장의 다른 시그니의 그 문구가 7000이면 15000
function aux.BanishPowerLimit(e, n)
  local h = e:GetHandler()
  if n == 7000 and h:IsSigni() and h:IsLocation(LOCATION_SZONE) and not h:IsCardName(2351)
    and Duel.GetMatchingGroup(function(x) return x:IsCardName(2351) and x:HasAbility() end, e:GetHandlerPlayer(), LOCATION_SZONE, 0, nil):GetCount() > 0 then return 15000 end
  return n
end

function aux.BanishPowerTarget(n)
  return function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return true end
    local m = aux.BanishPowerLimit(e, n)
    Duel.SelectTarget(tp, function(c) return c:IsSigni() and c:GetPower() <= m end, tp, 0, LOCATION_SZONE, 1, 1, nil)
  end
end

-- 「それをバニッシュする」 처리. e:SetOperation(aux.BanishOp)
function aux.BanishOp(e, tp)
  local tc = Duel.GetFirstTarget()
  if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
end

-- ── 에나 ──

-- 「【エナチャージＮ】」·「デッキの上からカードをＮ枚エナゾーンに置く」 처리 함수. 조건은 효과 쪽에서 SetCondition으로 붙인다
function aux.EnaChargeOp(n)
  return function(e, tp) Duel.EnaCharge(tp, n) end
end

-- ── 덱 ──

-- 「デッキから…を（N枚まで）探して」: 덱을 전부 보고 맞는 카드를 0~max장 고른다. 있어도 찾지 않았다고 할 수 있다(용어집: 探す).
-- 고른 묶음만 돌려준다. 어디에 놓을지와 셔플(aux.ShuffleDeck)은 부른 쪽이 한다
function aux.Search(tp, filter, max)
  -- 「デッキからカードを探している間、このカードを公開し…を支払ってもよい。そうした場合、これを手札に加える」(WXK06-029 FAQ 1)
  for x in Duel.GetMatchingGroup(function(y) return y:HasKeyword(EFFECT_SEARCH_REVEAL) end, tp, LOCATION_MDECK, 0, nil):Iter() do
    local cost = x:GetSearchRevealCost()
    if Duel.CanPayEna(tp, cost) and Duel.SelectYesNo(tp, x) then
      Duel.RevealCards(Group.CreateGroup(x))
      if Duel.PayEna(tp, cost) then Duel.SendToHand(x) end
    end
  end
  Duel.ConfirmCards(tp, Duel.GetMatchingGroup(nil, tp, LOCATION_MDECK, 0, nil))
  return Duel.SelectCards(tp, Duel.GetMatchingGroup(filter, tp, LOCATION_MDECK, 0, nil), 0, max)
end

-- 「デッキをシャッフルする」
function aux.ShuffleDeck(tp) Duel.SendToDeckShuffle(Group.CreateGroup(), tp) end

-- 「デッキから…を（N枚まで）探して公開し手札に加え、デッキをシャッフルする」.
-- 덱을 전부 보고, 맞는 카드를 0~max장 골라 공개하고 패에, 그다음 섞는다. 있어도 찾지 않았다고 할 수 있다(용어집: 探す). 패에 넣은 묶음
function aux.SearchToHand(tp, filter, max)
  local g = aux.Search(tp, filter, max)
  if g:GetCount() > 0 then
    Duel.RevealCards(g)
    Duel.SendToHand(g)
  end
  aux.ShuffleDeck(tp)
  return g
end

-- 「デッキの上からカードをN枚公開し(見て)、その中から…をmin~max枚手札に加え」. hidden이면 자기만 본다(filter가 있으면 고른 카드는 공개).
-- 나머지는 부른 쪽이 옮긴다: local picked,rest=aux.ExcavateToHand(tp,5,filter,0,1)  Duel.SendToTrash(rest,REASON_EFFECT)
function aux.ExcavateToHand(tp, n, filter, min, max, hidden)
  -- 공개면 aux.RevealTop(《グリッド》 +1), 보기(hidden)면 n장 그대로
  local g = hidden and Duel.GetDecktopGroup(tp, n) or aux.RevealTop(tp, n)
  if g:GetCount() == 0 then return g, Group.CreateGroup() end
  if hidden then Duel.ConfirmCards(tp, g) end
  local sg = Duel.SelectCards(tp, filter and g:Filter(filter, nil) or g, min, max)
  local rest = g:Filter(function(x) return not sg:IsContains(x) end, nil)
  if sg:GetCount() > 0 then
    if hidden and filter then Duel.RevealCards(sg) end
    Duel.SendToHand(sg)
  end
  return sg, rest
end

-- ── 패 ──

-- 「(플레이어 p는) 手札をN枚捨てる」: p가 고른다. 모자라면 있는 만큼. 버린 장수
function aux.Discard(p, n)
  n = math.min(n, Duel.GetMatchingGroup(nil, p, LOCATION_HAND, 0, nil):GetCount())
  if n <= 0 then return 0 end
  return Duel.SendToTrash(Duel.SelectDiscard(p, n, n), REASON_EFFECT + REASON_DISCARD)
end

-- 「手札から…をN枚公開する」: 0장 또는 N장(패는 비공개 영역이라 공개하지 않아도 된다. WDK08-Y01 FAQ 3).
-- n이 nil이면 「好きな枚数」(0장~전부). 공개한 묶음(안 했으면 빈 묶음)
function aux.RevealFromHand(tp, filter, n)
  local g = Duel.GetMatchingGroup(filter, tp, LOCATION_HAND, 0, nil)
  if n and g:GetCount() < n then return Group.CreateGroup() end
  if n then Duel.SetSelectCheck(function(sg) return sg:GetCount() == 0 or sg:GetCount() == n end) end
  local sg = Duel.SelectCards(tp, g, 0, n or g:GetCount())
  if sg:GetCount() == 0 then return sg end
  Duel.RevealCards(sg)
  return sg
end

-- 「それぞれ名前の異なる…N枚」의 후보: 같은 카드는 한 장만 남긴다(트래시·에나처럼 어느 것을 골라도 같은 곳에서)
function aux.OnePerName(g)
  local seen = {}
  return g:Filter(function(x)
    local dup = seen[x:GetCode()]
    seen[x:GetCode()] = true
    return not dup
  end, nil)
end

-- 「それらを好きな順番でデッキの一番上に戻す」: 고른 순서대로 덱 위에(처음 고른 카드가 맨 위)
-- ホログラフの効果で「あなたのデッキの一番上を公開する」: 그 카드(없으면 nil). EFFECT_HOLOGRAPH_PEEK면 먼저 3장을 보고
-- 좋아하는 순서로 덱 위에 돌려놓는다(WX16-004). 공개는 부르는 쪽이 한다
function aux.HolographTop(tp)
  if Duel.IsPlayerAffected(tp, EFFECT_HOLOGRAPH_PEEK) then
    local g = Duel.GetDecktopGroup(tp, 3)
    if g:GetCount() > 0 then
      Duel.ConfirmCards(tp, g)
      aux.ToDeckTopInOrder(tp, g)
    end
  end
  return Duel.GetDecktopGroup(tp, 1):GetFirst()
end

function aux.ToDeckTopInOrder(tp, g)
  local list = {}
  for c in Duel.SelectOrder(tp, g):Iter() do list[#list + 1] = c end
  for i = #list, 1, -1 do Duel.SendToDeckPosition(list[i], 1) end
end

-- 「好きな順番でライフクロスの一番上に戻す」: 처음 고른 카드가 맨 위. 라이프 클로스 안의 순서만 바뀌어 「加えられた」가 아니다(WD06-007 FAQ 2)
function aux.ToLifeTopInOrder(tp, g)
  local list = {}
  for c in Duel.SelectOrder(tp, g):Iter() do list[#list + 1] = c end
  for i = #list, 1, -1 do Duel.SendToLife(list[i]) end
end

function aux.BloodArm(tp, c, loc)
  local g = Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSameName(c) and x ~= c end, tp, loc, 0, nil)
  local hidden = loc == LOCATION_HAND or loc == LOCATION_MDECK
  if loc == LOCATION_MDECK then Duel.ConfirmCards(tp, Duel.GetMatchingGroup(nil, tp, LOCATION_MDECK, 0, nil)) end
  local pick = Duel.SelectCards(tp, g, hidden and 0 or math.min(1, g:GetCount()), 1):GetFirst()
  local ok = pick ~= nil and Duel.BloodArm(c, pick)
  if loc == LOCATION_MDECK then Duel.SendToDeckShuffle(Group.CreateGroup(), tp) end
  return ok
end

-- ── 클래스 ──
-- 클래스는 (系統, 種族) 쌍의 코드다(系統 << 16 | 種族). 상수 SYS_*·RACE_*·LRIG_*는 classes.lua(카드 DB의 classes 표).
-- c:GetClasses()는 코드 목록이라 좌우가 다 같아야 같은 클래스다(＜精像：悪魔＞ ≠ ＜奏像：悪魔＞. WXDi-D01-012 FAQ 2).
-- 스펠 등 클래스가 없는 카드는 빈 목록(WXDi-D01-004 FAQ 3).

-- 클래스 코드 하나. EFFECT_ADD_CLASS 값 등: e:SetValue(aux.Class(SYS_SEIGEN, 0))
function aux.Class(sys, race) return sys * 65536 + race end

-- 「＜…＞のシグニ」 필터. 0은 「아무거나」: aux.ClassFilter(0, RACE_YUGU)는 ＜遊具＞(精武·奏武 둘 다),
-- aux.ClassFilter(SYS_SEIZOU, 0)은 ＜精像＞(WX20-007, 奏像은 아니다)
function aux.ClassFilter(sys, race)
  return function(c) return c:IsSigni() and c:IsClass(sys, race) end
end

-- 「レベル１のシグニの場合」처럼 효과가 레벨 lv의 시그니인지 볼 때. 《ムーン・バイツ》는 덱·트래시에서 주인의 효과에
-- 레벨 1 시그니로 다뤄질 수 있다(EFFECT_ANY_LEVEL을 가진 스펠, WXDi-P05-086 FAQ 1). 그렇게 다루면 같은 효과에서 스펠은 아니다(WXDi-P13-049 FAQ 2)
function aux.IsLevelSigni(c, lv)
  return (c:IsSigni() or c:IsType(TYPE_SPELL)) and c:CanBeLevel(lv)
end

-- 묶음 안의 서로 다른 클래스 수(「クラスが合計３種類以上」. WXDi-D01-012 FAQ 1: 클래스 2개인 카드는 2종류)
function aux.ClassCount(g)
  local seen, n = {}, 0
  for c in g:Iter() do
    for _, cls in ipairs(c:GetClasses()) do
      if not seen[cls] then
        seen[cls] = true
        n = n + 1
      end
    end
  end
  return n
end

-- 「それぞれ異なるクラスを持つ」: 카드마다 서로 다른 클래스를 하나씩 맞출 수 있는가(이분 매칭).
-- ＜英知/遊具＞·＜宇宙/遊具＞·＜英知/トリック＞ 셋은 된다(WXDi-D01-004 FAQ 5, WXDi-D01-017 FAQ 2)
-- n을 주면 「g에서 서로 다른 클래스를 가진 n장을 고를 수 있는가」(WXDi-P00-023: 트래시에서 7장)
function aux.DistinctClasses(g, n)
  local cards = {}
  for c in g:Iter() do cards[#cards + 1] = c:GetClasses() end
  local owner = {}  -- 클래스 → 카드 번호
  local function try(i, visited)
    for _, cls in ipairs(cards[i]) do
      if not visited[cls] then
        visited[cls] = true
        if owner[cls] == nil or try(owner[cls], visited) then
          owner[cls] = i
          return true
        end
      end
    end
    return false
  end
  local matched = 0
  for i = 1, #cards do
    if try(i, {}) then matched = matched + 1 elseif not n then return false end
  end
  return not n or matched >= n
end

-- 「共通するクラスを持たない」: 어느 두 장도 같은 클래스를 갖지 않는다(WXDi-D01-004 FAQ 5)
function aux.NoCommonClass(g)
  local seen = {}
  for c in g:Iter() do
    for _, cls in ipairs(c:GetClasses()) do
      if seen[cls] then return false end
      seen[cls] = true
    end
  end
  return true
end

-- 「能力が同じシグニ」(WXK05-029): 텍스트 칸이 모두 같은 시그니 묶음의 번호. 묶음에 없으면 nil(같은 능력의 다른 시그니가 없다)
-- 코어는 카드 텍스트를 비교하지 않으므로 aux.ABILITY_GROUPS 표로 본다. 오리카는 표에 cid를 더한다
function aux.AbilityGroup(c)
  if not aux.ability_group_of then
    aux.ability_group_of = {}
    for i, g in ipairs(aux.ABILITY_GROUPS) do
      for _, cid in ipairs(g) do aux.ability_group_of[cid] = i end
    end
  end
  return aux.ability_group_of[c:GetCode()]
end

-- 모두 능력이 같은가(묶음이 같다)
function aux.SameAbility(g)
  local n
  for x in g:Iter() do
    local k = aux.AbilityGroup(x)
    if not k or (n and n ~= k) then return false end
    n = k
  end
  return true
end

-- BEGIN ability groups (tools/ability_groups.py가 만든다)
aux.ABILITY_GROUPS = {
  {55, 71, 72, 73},
  {157, 158, 159, 160},
  {207, 208, 209, 210},
  {411, 413, 414, 426, 428, 429, 441, 443, 444, 459, 461, 463, 475, 477, 479, 516, 518, 520, 532, 534, 536, 1120, 1122, 1123, 1182, 1184, 1186, 1197, 1199, 1201, 1210, 1212, 1214, 1296, 1298, 1300, 1310, 1312, 1314, 1516, 1528, 1541, 1554, 1568, 1582, 1597, 1612, 1628, 1642, 1658, 1673, 1688, 1703, 1718, 1719, 1733, 1748, 1763, 1778, 1802, 1803, 1820, 1860, 1867, 1878, 1888, 1890, 1892, 1895, 1949, 2018, 2021, 2023, 2026, 2029, 2032, 2034, 2037, 2048, 2050, 2052, 2055, 2057, 2059, 2063, 2065, 2068, 2093, 2097, 2101, 2104, 2114, 2116, 2118, 2127, 2130, 2132, 2217, 2320, 2417, 2437, 2441, 2444, 2940, 2942, 2944, 5409, 6253, 6255, 6257, 6262, 6264, 6266, 6270, 6272, 6274, 6279, 6280, 6282, 6340, 6342, 6344, 6350, 6352, 6354, 6359, 6361, 6363, 6368, 6370, 6372, 6517, 6519, 6525, 6527, 6533, 6535, 6541, 6543, 6673, 6684, 6687, 6695, 6698, 6756, 6761, 6770, 6773, 6781, 6784, 6844, 6855, 6858, 6866, 6869, 6945, 6958, 6965, 6968},
  {415, 1935},
  {445, 1950},
  {519, 521},
  {564, 2438, 2448},
  {640, 5032},
  {648, 4803},
  {865, 913, 4818, 5296, 5320},
  {871, 4734, 4946},
  {884, 885, 886, 887, 888, 889, 890, 891, 892, 893, 3670, 3671, 3672, 3673, 3674, 3675, 3676, 3677, 3678, 3679, 4070, 4171, 4549, 4550, 4711, 4738, 4752, 4753, 4766, 4778, 4779, 4794, 4902, 4973, 4974, 4975, 5191, 5192, 5193, 5258, 5259, 5260, 5261, 5262, 5327, 5328, 5329, 5330, 5331, 5332, 5407, 5408, 5779},
  {1031, 1032, 1033, 1034},
  {1124, 1441, 1943},
  {1174, 2454},
  {1185, 1187},
  {1225, 1227},
  {1257, 1259, 2527},
  {1285, 1286},
  {1383, 1386},
  {1414, 1417, 2503},
  {1479, 2867},
  {1505, 2523},
  {1515, 6268},
  {1529, 1542},
  {1540, 6347},
  {1553, 6357},
  {1596, 6276},
  {1611, 6366},
  {1643, 6520},
  {1672, 6547},
  {1855, 2415},
  {1870, 1873},
  {1894, 1897},
  {2117, 2121, 2124},
  {2324, 2326},
  {2371, 2372},
  {2436, 2440},
  {2442, 2445},
  {2443, 2446},
  {2451, 2455, 6774, 6776},
  {2506, 2509},
  {2573, 2574},
  {2657, 2660, 2664},
  {2710, 2712, 2713},
  {2723, 2725, 2728},
  {2806, 2807, 2808},
  {2824, 2826},
  {3318, 4748},
  {3411, 5951},
  {4059, 4458},
  {4886, 4955},
  {6239, 6833},
  {6332, 6654},
  {6345, 6348},
  {6521, 6523},
  {6529, 6603},
  {6536, 6538},
  {6676, 6679},
  {6825, 6927},
  {6944, 6947},
}
-- END ability groups
