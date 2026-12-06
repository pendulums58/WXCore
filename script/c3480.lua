-- WX24-P2-069 小砲　パンジャン
-- 【出】アップ状態のルリグ１体をダウンする：この方法でダウンしたルリグと共通する色を持つ対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 무색끼리는 공통하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>0 end
    local l=Duel.SelectCards(tp,g,1,1):GetFirst()
    e:SetLabel(l:GetColor())
    Duel.Down(l,REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col,m=e:GetLabel(),aux.BanishPowerLimit(e,3000)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m and x:GetColor()&col~=0 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
