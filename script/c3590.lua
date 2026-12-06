-- WX24-P4-008 緑衣之心
-- あなたのデッキの上からカードを３枚見る。その中からシグニを好きな枚数場に出し、カードを好きな枚数手札に加え、残りをエナゾーンに置く。その後、あなたのシグニ１体を対象とし、ターン終了時まで、それは【シュート】を得る。あなたのシグニ１体を対象とし、ターン終了時まで、それは【ランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 【シュート】와 【ランサー】는 다른 시그니에 줘도 된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      for x in Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,3):Iter() do Duel.PutOnField(x,tp) end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      local a=Duel.SelectCards(tp,rest,0,rest:GetCount())
      if a:GetCount()>0 then Duel.SendToHand(a) end
      rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToEna(rest) end
    end
    local a=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if a then aux.GrantKeyword(e,a,EFFECT_SHOOT) end
    local b=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if b then aux.GrantKeyword(e,b,EFFECT_LANCER) end
  end)
  c:RegisterEffect(e1)
end
