-- WX24-P2-040 シャドウ・ケージ
-- 対戦相手のトラッシュにあるいずれかのカードと同じ名前の、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local trash=Duel.GetMatchingGroup(nil,tp,0,LOCATION_TRASH,nil)
    Duel.SelectTarget(tp,function(x)
      if not x:IsSigni() then return false end
      for y in trash:Iter() do if x:IsSameName(y) then return true end end
      return false
    end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
