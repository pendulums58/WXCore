-- WXDi-P01-059 羅星　カリーナ
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。その後、そのカードがレベル１のシグニの場合、対戦相手のパワー8000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  -- 공개한 카드는 뒷면으로 돌린다(FAQ 1). 「その後」라 대상은 공개한 뒤에 고른다
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==1 end,nil):GetCount()==0 then return end
    local m=aux.BanishPowerLimit(e,8000)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if not tc or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
