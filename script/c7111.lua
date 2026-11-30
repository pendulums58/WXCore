-- WXK11-040 コードアート　トレットＲ・Ｏ・Ｂ
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニを、レベルの合計があなたのエナゾーンにあるカード名に《トレット》を含むシグニの枚数以下になるように好きな数対象とし、それらをエナゾーンに置く。
-- 【起】《ターン１回》エナゾーンからシグニ１枚をトラッシュに置く：あなたのデッキからこの方法でトラッシュに置いたシグニと同じ名前のシグニ１枚を探して公開し手札に加え、デッキをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  -- 「バニッシュされない」로 막지 못한다(FAQ 1). 3장이면 레벨 합계 3 이하(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSetCard(SET_TORETTO) end,tp,LOCATION_ENA,0,nil):GetCount()
    Duel.SetSelectCheck(function(g) local sum=0 for x in g:Iter() do sum=sum+x:GetLevel() end return sum<=n end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=n end,tp,0,LOCATION_SZONE,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToEna(g) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    e:SetLabel(x:GetCode())
    Duel.SendToTrash(x,REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    local cid=e:GetLabel()
    aux.SearchToHand(tp,function(x) return x:IsSigni() and x:IsCardName(cid) end,1)
  end)
  c:RegisterEffect(e2)
end
