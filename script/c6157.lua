-- WXEX2-44 高尚たる二筆　カツホク
-- 【常】：対戦相手のメインフェイズの間、シグニはバニッシュされない。
-- 【自】：あなたのアタックフェイズ開始時、プレイヤーを１人まで選ぶ。そのプレイヤーは、自分のトラッシュにあるすべてのカードをデッキに加えてシャッフルする。
-- 【自】：このシグニがアタックしたとき、対戦相手のすべてのシグニをエナゾーンに置く。あなたの場に白の＜美巧＞のシグニがある場合、対戦相手のエナゾーンからすべてのカードを手札に戻す。
-- ライフバースト：対戦相手のパワー8000以上のすべてのシグニをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 양쪽 시그니 모두(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_MOVE)
  e1:SetValue(NOMOVE_BANISH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and Duel.GetPhase()==PHASE_MAIN end)
  c:RegisterEffect(e1)
  -- 아무도 고르지 않아도 된다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    if m==2 then return end
    local p=m==0 and tp or 1-tp
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,p,LOCATION_TRASH,0,nil),p)
  end)
  c:RegisterEffect(e2)
  -- 「バニッシュされない」도 에나로, 「バニッシュされたとき」는 아니다(FAQ 3). 옮긴 시그니까지 패로(FAQ 4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ATTACK)
  e3:SetOperation(function(e,tp)
    Duel.SendToEna(Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil),REASON_EFFECT)
    if Duel.GetMatchingGroup(function(x) return aux.ClassFilter(0,RACE_BIKOU)(x) and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
      local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
      if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()>=8000 end,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToEna(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
