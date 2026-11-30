-- WXDi-P00-009 目醒めし者　タウィル＝トレ
-- 【チーム】＜アンシエント・サプライズ＞
-- 【チーム起】《ターン１回》手札から赤のカードを２枚捨てる：カードを２枚引く。
-- 【出】：あなたのデッキの上からカードを３枚見る。その中から赤のカードを好きな枚数公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
s.team="アンシエント・サプライズ"
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  -- 2장이 없으면 1장도 버릴 수 없다(FAQ 2)
  e1:SetCost(aux.DiscardCost(2,function(x) return x:IsColor(COLOR_RED) end))
  e1:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  -- 덱이 3장보다 적으면 남은 만큼(FAQ 3)
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,3,function(x) return x:IsColor(COLOR_RED) end,0,3,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
