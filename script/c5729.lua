-- WXDi-P13-036 イオナ・ザ・ビーム
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。あなたの場にあるシグニが持つ色が合計２種類以上ある場合、代わりにそれをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 시그니 1체가 2색을 가져도, 2체가 1색씩이어도 2종류. 무색은 세지 않는다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local bits=0
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do bits=bits|x:GetColor() end
    local n=0
    for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
    if n>=2 then Duel.SendToTrash(tc,REASON_EFFECT) else Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
