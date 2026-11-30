-- WXK11-057 コードＶＬ　えま★おうがすと
-- 【自】：このシグニがアタックしたとき、対戦相手のパワー8000以下のシグニ１体を対象とし、あなたの場にある他のシグニが持つ色が合計２種類以上ある場合、それをバニッシュする。
-- 【出】手札を１枚捨てる：あなたのトラッシュからレベル２以下のシグニ１枚を対象とし、あなたのターンの場合、それを場に出す。
-- ライフバースト：あなたのトラッシュからレベル２以下のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
-- 「あなたの場にある他のシグニが持つ色が合計Ｎ種類」: 무색은 세지 않는다. 두 색을 가진 시그니는 혼자서 2가지(FAQ 1·2)
function s.colors(h,tp)
  local bits=0
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,h):Iter() do bits=bits|x:GetColor() end
  local n=0
  for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
  return n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.colors(e:GetHandler(),tp)>=2 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(aux.DiscardCost(1))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,2) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.GetTurnPlayer()==tp then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,2) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
