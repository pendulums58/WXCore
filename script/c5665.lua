-- WXDi-P12-046 幻竜姫　遊月//ディソナ
-- 【自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、対戦相手のパワー12000以下のシグニ１体を対象とし、あなたのエナゾーンから《ディソナアイコン》のカード１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
-- 【自】：あなたのメインフェイズ以外でこのシグニがバニッシュされたとき、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트보다 먼저 발동한다(턴 플레이어부터, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) return ep~=tp and Duel.GetCrusher()==e:GetHandler() end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=aux.BanishPowerLimit(e,12000)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=n end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0 and tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetCondition(function(e,tp) return not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN) end)
  e2:SetOperation(function(e,tp)
    local en=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if en:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,en,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
