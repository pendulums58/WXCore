-- WX26-P1-097 THINKING
-- カードを２枚引き、あなたの手札からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置する。
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then
      local pick=Duel.SelectCards(tp,hg,0,1):GetFirst()
      if pick then Duel.SetMagicBox(pick,tp) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  lb:SetOperation(function(e)
    local g=Duel.GetTargets()
    if g then for tc in g:Iter() do if tc:IsLocation(LOCATION_SZONE) then Duel.Down(tc,REASON_EFFECT) end end end
  end)
  c:RegisterEffect(lb)
end
