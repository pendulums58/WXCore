-- WXDi-P13-005 BRAIN HEARTS
-- カードを２枚引き、手札を１枚捨てる。その後、対戦相手のレベル１のシグニ１体を対象とし、それをバニッシュする。この効果によって捨てたカードが《ディソナアイコン》の場合、代わりに対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 덱이 0장이 되어도 끝까지 처리한다(FAQ 1)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local dis=false
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 then
      local x=Duel.SelectDiscard(tp,1,1):GetFirst()
      dis=x:IsSetCard(SET_DISSONA)
      Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)
    end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and (dis or x:GetLevel()==1) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
