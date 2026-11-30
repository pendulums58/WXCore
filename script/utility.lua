-- 공용 헬퍼. 코어가 카드 스크립트보다 먼저 읽는다.
-- 같은 판정이 카드 3장 이상에 나오면 여기로 뽑는다(CLAUDE.md: 카드 스크립트 규칙).
aux = aux or {}

-- ── 효과 설명 번호(설계: 효과 설명 문자열) ──
-- desc = cid × 32 + slot. slot 0~15 = str(모드·안내), 16~30 = 능력 줄 0~14, 31 = 라이프 버스트
-- e:SetDescription(aux.Ability(id,0)) / Duel.SelectOption(tp, aux.Stringid(id,0), aux.Stringid(id,1))
function aux.Stringid(id, n) return id * 32 + n end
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

-- 「カード名に《X》を含む」(루리그). 코어는 카드 이름을 모르므로 공식 카드의 cid 목록으로 본다(tools/build_db.py 기준). 오리카 이름은 들어가지 않는다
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
    return rp ~= e:GetHandlerPlayer() and (to == 0 or to_loc & to ~= 0) and (not extra or extra(e, x, to_loc, reason, rp))
  end)
  return e1
end

-- 《サーバント　ＺＥＲＯ》(레벨 1, ＜精元＞, 파워 1000, 무색, 능력 없음). 「…を《サーバント　ＺＥＲＯ》にする」는 이 카드가 된다(Duel.BecomeCopy·EFFECT_COPY)
aux.SERVANT_ZERO = 5409

aux.NAMES = {
  ["楓"] = {382, 1781, 1784, 1787, 1790, 1793, 1794, 1795, 4727, 7071},
  ["凛"] = {382, 1083, 1544, 1782, 1785, 1788, 1791, 1793, 1794, 1795, 4728, 5854, 5976, 6849, 7072},
  ["美兎"] = {382, 712, 1069, 1783, 1786, 1789, 1792, 1793, 1794, 1795, 4488, 4489, 4490, 4497, 4498, 4499, 4500, 4501, 4502, 4503, 6795, 6796, 6797, 6798},
  ["弓"] = {50, 415, 1239, 1566, 1863, 1864, 2614, 2633},
  ["ダイオ姫"] = {2142},
  ["幻竜姫"] = {483, 575, 757, 1266, 1451, 3341, 3915, 4134, 4325, 5440, 5485, 5665, 6068, 6148, 6645, 6646},
  ["フレイスロ"] = {104, 2140, 2205, 2547, 2569, 2570, 2571, 2688, 2696, 2717, 2718, 2719, 4815, 6094, 6173},
  ["ローメイル"] = {410, 692, 3279},
  ["セイリュ"] = {1129, 3324},
  ["メツム"] = {440},
  ["タマ"] = {1, 5, 161, 164, 254, 255, 256, 257, 258, 288, 293, 296, 403, 404, 405, 406, 407, 594, 595, 672, 768, 780, 821, 837, 948, 960, 961, 962, 963, 1028, 1112, 1113, 1189, 1190, 1191, 1192, 1193, 1232, 1233, 1398, 1399, 1400, 1401, 1402, 1531, 1532, 1823, 1827, 1828, 1829, 1900, 1959, 1999, 2004, 2173, 2181, 2380, 2389, 2458, 2464, 2674, 3039, 3043, 3270, 3354, 3593, 3884, 4755, 4756, 4796, 5124, 5637, 5646, 5647, 5876, 5892, 5893, 5894, 6035, 6114, 6289, 6294, 6383, 6880, 6881, 6882, 6883, 6884, 6885, 6886},
  ["盾"] = {549, 1242, 1244, 1407, 1408, 1411, 1414, 1415, 1418, 1420, 1861, 1862, 2227, 2687, 3068, 3069, 3139, 5598, 6087},
  ["ガーネットスター"] = {574},
  ["バオバブーン"] = {582, 7138},
  ["スノークイーン"] = {570, 4316},
  ["ニホニンギョ"] = {588, 4436, 7136},
  ["ニャローブ"] = {568},
  ["クイン"] = {569, 4939, 7093},
  ["オダノブ"] = {571, 7114},
  ["イリスアゲート"] = {573},
  ["ムシュフシュ"] = {575},
  ["ハニトラ"] = {576, 5389},
  ["Ｎｅ"] = {577},
  ["Ｃ・Ｍ・Ｒ"] = {578, 2692, 7139},
  ["デメニギス"] = {579},
  ["コンテンポラ"] = {580, 3326, 7097},
  ["シュレデ"] = {581, 4433, 7121},
  ["ウェディング"] = {583, 4324, 7108},
  ["ルシファル"] = {585, 5291},
  ["アークゲイン"] = {586, 786, 1237, 6306, 6901, 7092},
  ["リカブト"] = {587, 4777, 7088},
  ["インフル"] = {589, 4327, 5011, 7140},
  ["ヨグソトス"] = {590, 4867},
  ["アラクネ・パイダ"] = {591, 4080, 7112},
  ["ウサ"] = {229, 584, 1728, 4751, 6454},
  ["サーバント"] = {55, 71, 72, 73, 157, 158, 159, 160, 207, 208, 209, 210, 273, 305, 1031, 1032, 1033, 1034, 2031, 2422, 2501, 2693, 5409, 6403, 6571, 7118},
  ["剣"] = {66, 126, 411, 413, 414, 1416, 1860, 1973, 1974, 2108, 2112, 2341, 2347, 2362, 2404, 2410, 2411, 2423, 2425, 2427, 2992, 2993, 4617},
  ["エナジェ"] = {1235, 1236, 3379, 4940, 5442, 6910, 7103},
  ["アダマスフィア"] = {1842, 3382, 4737, 7125},
  ["パルテノ"] = {1971, 3918, 4868, 1930},
  ["リメンバ"] = {29, 30, 31, 32, 33, 63, 112, 180, 340, 355, 702, 1600, 1601, 1602, 1603, 2590, 3041, 3513, 3514, 3515, 3516, 3595, 5520, 5525, 5526, 5701, 5706, 5707, 5708, 6036, 6115, 6291, 6297, 6298, 6299, 6388},
  ["拳"] = {568, 1240, 2156, 2157, 2158, 2694, 2711, 3138},  -- 시그니
  ["花代"] = {2, 6, 503, 603, 632, 818, 1114, 1115, 1824, 1825, 1831, 1832, 1833, 1960, 2074, 2248, 2255, 2388, 2460, 2469, 2675, 2971, 3283, 3355, 3596, 5521, 5634, 5640, 5641, 6040, 6120},
  ["ピルルク"] = {3, 7, 234, 504, 607, 828, 1029, 1116, 1117, 1275, 1276, 1423, 1424, 1425, 1426, 1506, 1585, 1834, 1835, 1961, 2006, 2075, 2249, 2258, 2461, 2471, 2532, 2541, 2669, 2677, 2909, 2910, 2974, 3298, 3356, 3599, 3998, 3999, 4000, 4397, 4821, 5577, 5703, 5712, 5713, 5714, 5787, 5792, 5793, 6044, 6125, 6196, 6206, 6377, 6387, 6888, 6889, 6890, 6891, 6892, 6893, 6894},
  ["緑姫"] = {4, 611, 612, 839, 1126, 1127, 1826, 1836, 1837, 1838, 1839, 1962, 2007, 2076, 2175, 2187, 2462, 2473, 2679, 2977, 3314, 3357, 3602, 5523, 5704, 5715, 5716, 5717, 6048, 6129},
  ["遊月"] = {25, 49, 361, 365, 417, 418, 419, 420, 604, 605, 827, 1262, 1263, 1442, 1443, 1444, 1445, 1446, 1661, 1662, 1663, 1901, 1905, 2000, 2005, 2078, 2540, 2593, 3169, 3437, 3438, 3439, 3597, 4103, 4104, 4105, 5272, 5274, 5275, 5786, 5790, 5791, 6041, 6121, 6460, 6476, 6477, 6478, 6560},
  ["エルドラ"] = {24, 42, 48, 359, 608, 609, 1137, 1138, 1139, 1140, 1363, 1364, 1365, 1366, 1376, 1615, 1616, 1617, 1618, 1902, 1906, 2079, 2381, 2392, 2595, 3035, 3520, 3601, 5414, 5872, 5880, 5881, 5882, 6045, 6126, 6459, 6472, 6473, 6474, 6558},
  ["ミルルン"] = {45, 98, 450, 451, 452, 453, 1108, 2001, 2080, 2136, 2174, 2184, 2391, 3045, 3233, 3885, 5522, 6046, 6127},
  ["ウムル"] = {34, 99, 110, 163, 197, 264, 301, 307, 376, 616, 617, 739, 968, 969, 970, 971, 1166, 1676, 1677, 1678, 1679, 1964, 1965, 1966, 2138, 2544, 2981, 3239, 3889, 4845, 4846, 4847, 5206, 5969, 6055, 6135, 6629, 6630, 6631, 6632},
  ["アン"] = {44, 97, 466, 467, 468, 469, 523, 635, 829, 948, 1073, 1095, 1107, 2002, 2081, 2137, 2250, 2262, 2394, 2682, 3047, 3236, 3521, 3604, 4486, 4536, 4537, 4569, 4718, 5415, 5416, 5788, 5794, 5795, 6049, 6130},
  ["タウィル"] = {100, 109, 113, 197, 263, 287, 301, 354, 383, 496, 497, 498, 499, 500, 501, 598, 599, 634, 721, 894, 964, 965, 966, 967, 1068, 1682, 1751, 1752, 1753, 1754, 2135, 2334, 2537, 3042, 3231, 3883, 4701, 4702, 4839, 4840, 4841, 4842, 4843, 4844, 5144, 5205, 5371, 5445, 5964, 6037, 6800, 6801, 6802, 6803},
  ["ユラギ"] = {2565, 3253, 3546, 5404, 6164, 6907, 6930, 7098},
  ["サユラギ"] = {2565, 3546, 5404, 7098},
  ["オサキ"] = {1845},
  ["アロス"] = {234, 828, 1423, 1424, 1425, 1426, 1506, 1585, 2909, 2910, 3312, 4397, 5558, 5577, 5667, 5787, 5792, 5793, 5926, 6125, 6196, 6206, 6387, 6559, 6993},
  ["槍"] = {9, 235, 520, 1235, 1236, 1511, 1514, 1515, 1567, 2091, 2110, 2143, 2346, 2790, 2850, 2871, 5184, 5281, 5771, 5933, 6087, 6141, 6910},
}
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

function aux.NameHas(c, key)
  local t = aux.NAMES[key]
  if not t then return false end
  local cid = c:GetCode()
  for _, v in ipairs(t) do if v == cid then return true end end
  return false
end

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
  if chk == 0 then return e:GetHandler():IsUp() end
  Duel.Down(e:GetHandler(), REASON_COST)
end

-- 「手札を(…を)N枚捨てる」 코스트. e:SetCost(aux.DiscardCost(1,filter)). filter(c)는 없어도 된다
function aux.DiscardCost(n, filter)
  return function(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then return Duel.GetMatchingGroup(filter, tp, LOCATION_HAND, 0, nil):GetCount() >= n end
    Duel.SendToTrash(Duel.SelectDiscard(tp, n, n, filter), REASON_COST + REASON_DISCARD)
  end
end

-- ── 능력 부여 ──

-- 「ターン終了時まで、それは【…】を得る」·「アタックできない」: 카드가 얻는 능력. 대상 고정([まで]). reset 기본 = 턴 종료 시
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
    if c:IsLocation(LOCATION_SZONE) and (Duel.ReplaceBanish(c) or aux.LeaveGuard(c)) then n = n + 1 else g:AddCard(c) end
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
function aux.LeaveGuard(c)
  for _, ge in ipairs(Duel.GetLeaveGuards(c)) do
    local h = ge:GetHandler()
    if Duel.SelectYesNo(h:GetControler(), h, ge:GetDescription()) then
      local op = aux.LEAVE_GUARD_OPS[h:GetOriginalCode()]
      if op then op(ge, c) else aux.AddPower(ge, h, ge:GetValue()) end  -- [まで] ターン終了時まで
      return true
    end
  end
  return false
end

-- 효과로 장에서 옮기는 함수도 같다. 코스트·룰로 옮기는 것(reason에 REASON_EFFECT가 없음)은 대신할 수 없다
for _, name in ipairs{"SendToTrash", "SendToHand", "SendToEna", "SendToLife", "Exclude", "SendToDeckBottom", "SendToDeckPosition", "SendToDeckShuffle"} do
  local raw = Duel[name]
  local moves = name:sub(1, 10) ~= "SendToDeck"  -- 두 번째 인자가 이유인 함수
  Duel[name] = function(x, a, ...)
    if not x or (moves and a and a & REASON_EFFECT == 0) then return raw(x, a, ...) end
    local g, n = Group.CreateGroup(), 0
    if type(x) == "table" then
      for c in x:Iter() do if aux.LeaveGuard(c) then n = n + 1 else g:AddCard(c) end end
    elseif aux.LeaveGuard(x) then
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
  local g = Duel.GetDecktopGroup(tp, n)
  if g:GetCount() == 0 then return g, Group.CreateGroup() end
  if hidden then Duel.ConfirmCards(tp, g) else Duel.RevealCards(g) end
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
function aux.DistinctClasses(g)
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
  for i = 1, #cards do
    if not try(i, {}) then return false end
  end
  return true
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
