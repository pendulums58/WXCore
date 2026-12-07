-- WX25-CD1-15 和楽チセ
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンに＜ブルアカ＞のカードが３枚以上ある場合、対戦相手のパワー10000以下のシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【絆自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、【エナチャージ１】をする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil):GetCount()>=3 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{G}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}{C}") and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EVENT_CRUSHED)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCountLimit(1)
  eb:SetCondition(aux.BondCon(function(e,tp,eg,ep) return ep~=tp and Duel.GetCrusher()==e:GetHandler() end))
  eb:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(eb)
end
