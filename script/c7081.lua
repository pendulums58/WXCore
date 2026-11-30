-- WXK11-010 水天二碧
-- 以下の３つを行う。
-- ①カードを３枚引く。
-- ②対戦相手のシグニを２体まで対象とし、《青》《青》《青》を支払ってもよい。そうした場合、それらをダウンする。
-- ③《緑》を支払ってもよい。そうした場合、【エナチャージ２】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    local function pay(cost) return Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost) end
    -- 순서는 ①②③. 덱이 다 떨어져도 리프레시는 처리가 끝난 뒤(FAQ 1·2)
    Duel.Draw(tp,3)
    local g=Duel.GetTargets()
    if g:GetCount()>0 and pay("{U}{U}{U}") then
      for tc in g:Iter() do if tc:IsRelateToEffect(e) then Duel.Down(tc) end end
    end
    if pay("{G}") then Duel.EnaCharge(tp,2) end
  end)
  c:RegisterEffect(e1)
end
