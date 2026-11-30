-- WXDi-P01-024 バン＝ピアニッシモ
-- 【出】：対戦相手のレベル３のシグニ１体を対象とし、それをバニッシュする。あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 앞의 대상이 없어도 뒤는 처리한다(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==3 end,tp,0,LOCATION_SZONE,1,1,nil):GetCount()
    e:SetLabel(n)
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local list={}
    for x in Duel.GetTargets():Iter() do list[#list+1]=x end
    local i=1
    if e:GetLabel()>0 then
      if list[1]:IsRelateToEffect(e) then Duel.Banish(list[1]) end
      i=2
    end
    if list[i] and list[i]:IsRelateToEffect(e) then Duel.SendToHand(list[i]) end
  end)
  c:RegisterEffect(e1)
end
