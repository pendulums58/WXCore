-- WXDi-P08-064 蒼天　カナロア
-- 【出】：あなたの場にいる青のルリグ１体につき対戦相手のシグニを１体まで対象とし、それらを凍結する。
-- （凍結されたシグニは次の自分のアップフェイズにアップしない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLUE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()
    if n>0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,n,nil) end
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Freeze(x) end end
  end)
  c:RegisterEffect(e1)
end
