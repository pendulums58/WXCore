-- WX25-P1-093 翠美　ユーフォニアム
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー8000以下のシグニ１体を対象とし、あなたのエナゾーンからそれと共通するクラスを持つシグニ１枚をトラッシュに置きアップ状態のこのシグニをダウンしてもよい。そうした場合、それをバニッシュする。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
local function share(a,b)
  for _,k in ipairs(a:GetClasses()) do for _,k2 in ipairs(b:GetClasses()) do if k==k2 then return true end end end
  return false
end
function s.initial_effect(c)
  local a1=Effect.CreateEffect(c)
  a1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  a1:SetDescription(aux.Ability(id,0))
  a1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  a1:SetRange(LOCATION_SIGNI)
  a1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  a1:SetTarget(aux.BanishPowerTarget(8000))
  a1:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e)) or not (h:IsLocation(LOCATION_SIGNI) and h:IsUp()) then return end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and share(x,tc) end,tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)==0 then return end
    Duel.Down(h)
    Duel.Banish(tc)
  end)
  c:RegisterEffect(a1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(lb)
end
