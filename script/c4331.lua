-- WX26-P1-069 聖将　リボク
-- 【出】手札から＜武勇＞のシグニを１枚捨てる：あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ターン１回》《コインアイコン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local f=function(x) return x:IsSigni() and x:IsClass(0, RACE_BUYU) end
    if chk==0 then return Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    local g=Duel.SelectDiscard(tp,1,1,f)
    return g:GetCount()==1 and Duel.SendToTrash(g,REASON_COST+REASON_DISCARD)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sg=Duel.SelectCards(tp,g,0,1)
    if sg:GetCount()>0 then Duel.SendToHand(sg,REASON_EFFECT) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
  end)
  c:RegisterEffect(e2)
end
