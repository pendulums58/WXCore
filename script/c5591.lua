-- WXDi-P11-033 カーニバル　-奪-
-- 【出】：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。その後、この方法で公開したシグニと同じレベルの対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local n=Duel.GetDecktopGroup(tp,3):Filter(Card.IsSigni,nil):GetCount()>0 and 1 or 0
    local got,rest=aux.ExcavateToHand(tp,3,Card.IsSigni,n,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    local x=got:GetFirst()
    if not x then return end
    local lv=x:GetLevel()
    local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetLevel()==lv end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
