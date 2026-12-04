-- WXDi-P07-064 羅星　ジオールタ
-- 【出】：あなたのデッキの上からカードを３枚公開し、それらのカードを好きな順番でデッキの一番下に置く。その後、この方法で公開されたすべてのカードがレベル１のシグニの場合、対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 2장 이하면 있는 만큼(FAQ 2). 모두 레벨 1 시그니여야 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,3)
    if g:GetCount()==0 then return end
    local all=g:Filter(function(x) return not (x:IsSigni() and x:GetLevel()==1) end,nil):GetCount()==0
    Duel.SendToDeckBottom(Duel.SelectOrder(tp,g),false)
    if not all then return end
    local lim=aux.BanishPowerLimit(e,3000)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
