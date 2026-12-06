-- WX24-P1-005 クリアー・マインド
-- 以下の３つから２つまで選ぶ。
-- ①対戦相手のルリグ１体を対象とし、それを凍結する。
-- ②対戦相手のパワー10000以下のシグニ１体を対象とし、それをデッキの一番下に置く。
-- ③カードを３枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()
    s.a=m&1~=0 and Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst() or nil
    s.b=m&2~=0 and Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() or nil
  end)
  e1:SetOperation(function(e,tp)
    if s.a and s.a:IsRelateToEffect(e) then Duel.Freeze(s.a) end
    if s.b and s.b:IsRelateToEffect(e) then Duel.SendToDeckBottom(s.b,false) end
    if e:GetLabel()&4~=0 then Duel.Draw(tp,3) end
  end)
  c:RegisterEffect(e1)
end
