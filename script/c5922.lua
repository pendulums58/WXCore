-- WXDi-P15-060 幻竜　遊月//THE DOOR
-- 【常】：あなたの場にあるシグニの下にカードがあるかぎり、このシグニのパワーは＋4000される。
-- 【常】：このカードの上にある＜解放派＞のシグニは「【自】：あなたのアタックフェイズ開始時、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。」を得る。
-- ライフバースト：対戦相手のパワー12000以下のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    for x in Duel.GetMatchingGroup(Card.IsSigni,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):Iter() do
      if x:GetUnderGroup():GetCount()>0 then return true end
    end
    return false
  end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=aux.CenterColor(1-tp)
    Duel.SelectTarget(tp,function(x) return x:GetColor()&col==0 end,tp,0,LOCATION_ENA,1,1,nil)
  end)
  g:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  -- [の間] 【常】 이 카드가 ＜解放派＞ 시그니의 아래에 있을 때. 2장이면 둘 다 얻는다(FAQ)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and s.kai(x) end)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,12000) end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0) or not Duel.SelectYesNo(tp) then return end
    if (aux.Discard(tp,1)>0) and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
