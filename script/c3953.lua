-- WX25-P1-096 幻竜　トリケラトプス
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー10000以上のシグニ１体を対象とし、あなたのエナゾーンから共通するクラスを持たないシグニ２枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local a1=Effect.CreateEffect(c)
  a1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  a1:SetDescription(aux.Ability(id,0))
  a1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  a1:SetRange(LOCATION_SIGNI)
  a1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  a1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  a1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==2 and aux.NoCommonClass(sg) end)
    if g:GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    local sg=Duel.SelectCards(tp,g,2,2)
    if sg:GetCount()==2 and Duel.SendToTrash(sg,REASON_EFFECT)==2 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(a1)
end
