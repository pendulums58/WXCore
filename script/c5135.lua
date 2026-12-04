-- WXDi-P04-020 エクスクロスファイア
-- 【出】：対戦相手のシグニ１体を対象とし、それのレベル１につき《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【出】：対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカードを２枚まで対象とし、それらをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local cost=string.rep("{C}",tc:GetLevel())
    if cost~="" and (not Duel.CanPayEna(tp,cost) or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,cost)) then return end
    if tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  -- 무색(サーバント ＃ 등)은 어느 색과도 공통하지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.NoCenterColor(1-tp),tp,0,LOCATION_ENA,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
-- 「p의 センタールリグと共通する色を持たない」 카드(무색은 어느 색과도 공통하지 않는다)
function s.NoCenterColor(p)
  return function(x)
    local lc=Duel.GetMatchingGroup(nil,p,LOCATION_LRIG,0,nil):GetFirst()
    return x:GetColor()&(lc and lc:GetColor() or 0)==0
  end
end
