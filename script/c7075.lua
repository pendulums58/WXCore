-- WXK11-004 大器晩熟
-- あなたのセンタールリグのレベル１につき対戦相手のエナゾーンにあるカードを１枚まで対象とし、対戦相手のすべてのシグニをゲームから除外する。エナゾーンにあるそれらをゲームから除外する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local n=lc and lc:GetLevel() or 0
    if n>0 then Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,0,n,nil) end
  end)
  e1:SetOperation(function(e,tp)
    -- 장에 시그니로 있는 것만(아래·붙은 카드는 아니다, FAQ 1)
    Duel.Exclude(Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil))
    local g=Group.CreateGroup()
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) and tc:IsLocation(LOCATION_ENA) then g:AddCard(tc) end
    end
    if g:GetCount()>0 then Duel.Exclude(g) end
  end)
  c:RegisterEffect(e1)
end
