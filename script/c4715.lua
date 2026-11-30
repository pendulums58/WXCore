-- WXDi-D02-07LT 【アシスト】アンジュ　レベル２
-- 【出】：対戦相手のレベル２以下のシグニ１体を対象とし、それをトラッシュに置く。対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 상대 시그니가 1체뿐이면 둘 다 그 시그니를 고르고, 위에서부터 처리해 트래시로 간다(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
    e:SetLabel(g:GetCount())
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local list={}
    for tc in Duel.GetTargets():Iter() do list[#list+1]=tc end
    local i=1
    if e:GetLabel()>0 then
      if list[1]:IsRelateToEffect(e) then Duel.SendToTrash(list[1],REASON_EFFECT) end
      i=2
    end
    if list[i] and list[i]:IsRelateToEffect(e) then Duel.SendToHand(list[i]) end
  end)
  c:RegisterEffect(e1)
end
