-- WXDi-P13-047 幻獣神　LOVIT//ディソナ
-- 【常】：あなたのターンの間、あなたの他の《ディソナアイコン》のシグニのパワーを＋3000する。
-- 【自】《ターン１回》：あなたのターンの間、対戦相手のルリグがグロウしたとき、対戦相手のエナゾーンからカード１枚を対象とし、それをトラッシュに置く。（そのルリグの【出】能力よりも先に発動する）
-- 【出】エナゾーンから《ディソナアイコン》のカード２枚をトラッシュに置く：対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.enacost(n)
  return function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>=n end
    Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_COST)
  end
end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() and x:IsSetCard(SET_DISSONA) end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 센터·어시스트 모두(FAQ 2). 그 루리그의 【出】(코스트 포함)보다 먼저 처리한다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_GROW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) return ep~=tp and Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCost(s.enacost(2))
  e3:SetTarget(aux.BanishPowerTarget(12000))
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
