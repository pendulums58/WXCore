-- WXEX2-64 幻水　サンマ
-- 【出】：あなたのデッキの一番上を公開する。それがレベル２以上の＜水獣＞のシグニの場合、それを手札に加える。
-- 【起】《ダウン》：対戦相手はデッキの一番上を公開する。その後、この方法で公開されたカードと同じ名前の対戦相手のシグニ１体を対象とし、それをデッキの一番上に置く。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 맞지 않으면 그대로 덱 위(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not x then return end
    Duel.RevealCards(x)
    if aux.ClassFilter(0,RACE_SUIJU)(x) and x:GetLevel()>=2 then Duel.SendToHand(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(1-tp,1):GetFirst()
    if not x then return end
    Duel.RevealCards(x)
    local tc=Duel.SelectTarget(tp,function(w) return w:IsSigni() and w:IsSameName(x) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.SendToDeckPosition(tc,1) end
  end)
  c:RegisterEffect(e2)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e9)
end
