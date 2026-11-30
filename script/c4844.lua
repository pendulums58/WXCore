-- WXDi-P00-012 タウィル＝バースト
-- 【出】：対戦相手のシグニを、レベルの合計が対戦相手のセンタールリグのレベル以下になるように好きな数対象とし、それらをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 상대 센터 Lv3이면 Lv3 1체, Lv2+Lv1, Lv1 3체(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    local lim=lc and lc:GetLevel() or 0
    Duel.SetSelectCheck(function(sg) local n=0 for x in sg:Iter() do n=n+x:GetLevel() end return n<=lim end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=lim end,tp,0,LOCATION_SZONE,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
  end)
  c:RegisterEffect(e1)
end
