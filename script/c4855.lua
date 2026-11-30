-- WXDi-P00-023 アト＝リペアー
-- 【出】：あなたのトラッシュから《ガードアイコン》を持たない、それぞれ異なるクラスを持つシグニ７枚を対象とし、それらをデッキに加えてシャッフルする。そうした場合、あなたのデッキの一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 맞는 7장이 없으면 1장도 대상으로 하지 않는다(FAQ 1). ＜精像：悪魔＞와 ＜奏像：悪魔＞는 다른 클래스(FAQ 2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local f=function(x) return x:IsSigni() and not x:HasGuardIcon() end
    local g=Duel.GetMatchingGroup(f,tp,LOCATION_TRASH,0,nil)
    if not aux.DistinctClasses(g,7) then return end
    Duel.SetSelectCheck(aux.DistinctClasses)
    Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,7,7,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()<7 then return end
    Duel.SendToDeckShuffle(g,tp)
    Duel.SendToLife(Duel.GetDecktopGroup(tp,1))
  end)
  c:RegisterEffect(e1)
end
