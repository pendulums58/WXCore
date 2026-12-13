-- WX24-P4-010 クリムゾン・リボーン
-- あなたのトラッシュからシグニを２枚まで対象とし、それらを場に出す。その後、あなたのシグニ１体を対象とし、ターン終了時まで、それは【アサシン】か【ダブルクラッシュ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 2장은 동시에 나온다: 그 둘끼리는 【ライズ】할 수 없다(FAQ 1). 【ライズ】 카드를 먼저 내서 원래 장에 있던 시그니 위에만 오르게 한다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    for _,rise in ipairs{true,false} do
      for x in g:Iter() do if x:HasRiseIcon()==rise then Duel.PutOnField(x,tp) end end
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if not tc then return end
    aux.GrantKeyword(e,tc,Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 and EFFECT_ASSASSIN or EFFECT_DOUBLE_CRUSH)
  end)
  c:RegisterEffect(e1)
end
