-- WXDi-P05-035 羅星姫　ドラコ
-- 【自】：あなたのアタックフェイズ開始時、あなたのデッキの上からカードを５枚公開し、それらのカードをシャッフルしてデッキの一番下に置く。その後、《無》《無》《無》《無》《無》《無》からこの方法で公開されたレベル１のシグニ１枚につき《無》を減らしたエナコストを支払ってもよい。そうした場合、対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 강제로 공개한다. 내지 않으면 대상도 고르지 않는다. 2체면 따로따로(FAQ 1~4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,5)
    local n=g:Filter(function(x) return x:IsSigni() and x:CanBeLevel(1) end,nil):GetCount()
    if g:GetCount()>0 then Duel.SendToDeckBottom(g,true) end
    local cost=string.rep("{C}",math.max(0,6-n))
    if cost~="" and not Duel.CanPayEna(tp,cost) then return end
    if not Duel.SelectYesNo(tp) then return end
    if cost~="" and not Duel.PayEna(tp,cost) then return end
    local lim=aux.BanishPowerLimit(e,12000)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
