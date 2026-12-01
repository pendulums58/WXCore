-- WXDi-P02-037 紅魔姫　ダッキ
-- 【自】《ターン１回》：あなたのライフクロス１枚がクラッシュされたとき、カードを１枚引く。
-- 【自】《ターン１回》：あなたのシグニ１体がコストかあなたの効果によって場からトラッシュに置かれたとき、【エナチャージ１】をする。
-- 【出】：あなたのライフクロス１枚をクラッシュしてもよい。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트와 어느 쪽을 먼저 발동할지 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) return ep==tp end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 리무브는 코스트도 효과도 아니다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if not (r&REASON_COST~=0 or r&REASON_EFFECT~=0 and rp==tp) then return false end
    return eg:Filter(function(x) return x:IsSigni() and x:IsPreviousLocation(LOCATION_SZONE) and x:GetPreviousControler()==tp end,nil):GetCount()>0
  end)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then Duel.Crush(tp,1) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(aux.BanishPowerTarget(8000))
  e4:SetOperation(aux.BanishOp)
  c:RegisterEffect(e4)
end
