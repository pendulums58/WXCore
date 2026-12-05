-- WXDi-P11-060 爆砲　タマ//メモリア
-- 【自】：このシグニがアタックしたとき、このシグニの左か右にダウン状態の＜ウェポン＞のシグニがある場合、対戦相手のパワー5000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【自】：このシグニがアタックしたとき、このシグニの左か右にダウン状態の＜アーム＞のシグニがある場合、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、《無》を支払ってもよい。そうした場合、それをトラッシュに置く。
local s,id=GetID()
function s.side(e,race)
  local h=e:GetHandler()
  return Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsDown() and x:IsClass(0,race) and h:IsAdjacent(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0
end
function s.pay(tp) return Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") end
function s.initial_effect(c)
  -- ＜アーム/ウェポン＞ 하나가 옆에 있으면 둘 다 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e) return s.side(e,RACE_WEAPON) end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.pay(tp) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e) return s.side(e,RACE_ARM) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=aux.CenterColor(1-tp)
    Duel.SelectTarget(tp,function(x) return x:GetColor()&col==0 end,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.pay(tp) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
