-- WXDi-CP02-065 鷲見セリナ
-- 【自】：あなたのターン終了時、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、あなたのエナゾーンから＜ブルアカ＞のカード２枚をトラッシュに置いてもよい。そうした場合、それを手札に加える。
-- 【絆常】：対戦相手のターンの間、このシグニは【シャドウ（レベル２以下）】を得る。
-- ライフバースト：カードを１枚引く。このターン、あなたの手札にあるシグニは《ガードアイコン》を得る。（《ガードアイコン》を持つシグニは【ガード】を得る）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp
      and Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil):GetCount()>=2
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if g:GetCount()<2 then return end
    Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】 【シャドウ（レベル２以下）】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  e2:SetValue(function(e,from) return (from:IsSigni() or from:IsType(TYPE_LRIG)) and from:GetLevel()<=2 end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    -- [の間] このターン
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetCode(EFFECT_GUARD_ICON)
    g:SetTargetRange(LOCATION_HAND,0)
    g:SetTarget(function(e2,x) return x:IsSigni() end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(lb)
end
