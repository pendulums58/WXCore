-- WX24-P4-031 バツ・ウォーター
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のルリグかシグニ１体を対象とし、それをダウンする。
-- ②対戦相手の赤か緑のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil)
    else
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsColor(COLOR_RED) or x:IsColor(COLOR_GREEN)) end,tp,0,LOCATION_SIGNI,1,1,nil)
    end
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then Duel.Down(tc) else Duel.SendToDeckBottom(tc) end
  end)
  c:RegisterEffect(e1)
end
