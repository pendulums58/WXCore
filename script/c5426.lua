-- WXDi-P08-031 リル・鼓舞
-- 【出】：カードを３枚引き、あなたの手札からシグニを１枚まで場に出す。その後、そのシグニよりパワーの低い対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 내지 않아도 된다. 냈으면 바니시는 강제(FAQ 1). 【常】의 ＋는 바로 적용된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local h=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_HAND,0,nil)
    local x=h:GetCount()>0 and Duel.SelectCards(tp,h,0,1):GetFirst()
    if not (x and Duel.PutOnField(x,tp) and x:IsLocation(LOCATION_SZONE)) then return end
    local p=x:GetPower()
    local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetPower()<p end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
