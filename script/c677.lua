-- WX26-P1-119 幻蟲　カメムシ
-- 【自】：このシグニがアタックしたとき、あなたの場にあるシグニが持つ色が合計２種類以上ある場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,nil)
    local mask=0
    for x in g:Iter() do mask=mask|x:GetColor() end
    local cnt=0
    for _,col in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do
      if (mask&col)~=0 then cnt=cnt+1 end
    end
    return cnt>=2
  end)
  e1:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e1)
end
