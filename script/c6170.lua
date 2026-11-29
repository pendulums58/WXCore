-- WXEX2-57 卓越の象徴　ダビデ
-- 【自】：このシグニがアタックしたとき、対象のあなたの緑の＜美巧＞のシグニ１体と同じレベルの対象の対戦相手のシグニ１体を手札に戻す。
-- 【出】《白》：このシグニをチアガールにする。
local s,id=GetID()
function s.initial_effect(c)
  -- 패로 돌아가는 것은 상대 시그니만(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local a=Duel.SelectTarget(tp,function(x) return aux.ClassFilter(0,RACE_BIKOU)(x) and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if not a then return end
    local lv=a:GetLevel()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:GetControler()~=tp and x:IsRelateToEffect(e) then Duel.SendToHand(x,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
end
