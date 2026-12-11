-- WX24-D1-10 ミラクル・チャージング
-- カードを３枚引くか【エナチャージ３】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,3) else Duel.EnaCharge(tp,3) end
  end)
  c:RegisterEffect(e1)
end
