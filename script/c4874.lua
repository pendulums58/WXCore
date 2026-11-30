-- WXDi-P00-046 コード２４３４　緑仙
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《コード２４３４　シスター・クレア》と《コード２４３４　ドーラ》がある場合、対戦相手のシグニ１体を対象とし、《白》《白》《無》を支払ってもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
local CLAIRE,DOLA=4872,4901  -- コード２４３４　シスター・クレア / ドーラ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    if Duel.GetTurnPlayer()~=tp then return false end
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil)
    local has=function(cid) return g:Filter(function(x) return x:GetCode()==cid end,nil):GetCount()>0 end
    return has(CLAIRE) and has(DOLA)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{W}{W}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{W}{W}{C}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
