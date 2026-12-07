-- WX25-P3-076 幻竜　オピオン
-- 【出】エナゾーンから＜龍獣＞のシグニ１枚をトラッシュに置く：対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。このコストで緑の＜龍獣＞のシグニをトラッシュに置いた場合、代わりに対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、対戦相手が《無》《無》《無》を支払わないかぎり、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    e:SetLabel(x:IsColor(COLOR_GREEN) and 1 or 0)
    Duel.SendToTrash(x,REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()==1 and 5000 or 3000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e9:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if not (tc and tc:IsRelateToEffect(e)) then return end if Duel.CanPayEna(1-tp,"{C}{C}{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}{C}{C}") then return end Duel.Banish(tc) end)
  c:RegisterEffect(e9)
end
