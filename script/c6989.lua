-- WXK10-015 サポーター　鈴原るる
-- あなたのセンタールリグが＜にじさんじ＞の場合、このキーを場に出すためのコストは《コインアイコン×0》になる。
-- 【常】：あなたが《赤》か《青》を支払う際、代わりに《白》を支払ってもよい。
-- 【起】《ターン１回》手札を１枚捨てる：対戦相手のレベル２以下のシグニ１体を対象とし、それを手札に戻す。
-- 【起】《アタックフェイズアイコン》このキーを場からルリグトラッシュに置く：対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 센터 루리그가 ＜にじさんじ＞면 키를 낼 코스트가 《コインアイコン×0》
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetCode(EFFECT_COIN_COST_ZERO)
  e0:SetRange(LOCATION_LDECK)
  e0:SetCondition(function(e)
    local lc=Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_LRIG,0,nil):GetFirst()
    return lc and lc:IsLrigType(LRIG_NIJISANJI)
  end)
  c:RegisterEffect(e0)
  -- [の間] 【常】 《赤》·《青》를 낼 때 《白》를 대신 낼 수 있다(백을 낼 수 있는 에나가 적·청도 낸다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_ADD_PAY_COLOR)
  e1:SetRange(LOCATION_KEY)
  e1:SetTargetRange(LOCATION_ENA,0)
  e1:SetTarget(function(e,x) return x:IsColor(COLOR_WHITE) end)
  e1:SetValue(COLOR_RED|COLOR_BLUE)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_KEY)
  e2:SetCountLimit(1)
  e2:SetCost(aux.DiscardCost(1))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp,eg)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.SendToHand(tc)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_KEY)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return e:GetHandler():IsLocation(LOCATION_KEY) end
    Duel.SendToLrigTrash(e:GetHandler(),REASON_COST)
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp,eg)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.SendToHand(tc)
    end
  end)
  c:RegisterEffect(e3)
end
