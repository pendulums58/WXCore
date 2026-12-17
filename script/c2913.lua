-- WX17-022 整理整頓
-- あなたか対戦相手のトラッシュにあるすべてのカードをデッキに加え、そのプレイヤーはデッキをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.STR.YOU,aux.STR.OPPONENT)==0 and tp or 1-tp
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,p,LOCATION_TRASH,0,nil),p)
  end)
  c:RegisterEffect(e1)
end
