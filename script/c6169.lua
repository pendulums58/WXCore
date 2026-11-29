-- WXEX2-56 羅星　シブンギ
-- 【出】：あなたのデッキの一番上を公開する。それがレベル２以上の＜宇宙＞のシグニの場合、それを手札に加える。
-- 【起】《ダウン》：対戦相手のレベル３以下の凍結状態のシグニ１体を対象とし、それを手札に戻す。
-- 【常】：【コンバート《青》】（エナコストを支払う際、このカードは《青》として支払える）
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
    if aux.ClassFilter(0,RACE_UCHU)(x) and x:GetLevel()>=2 then Duel.SendToHand(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.SelfDownCost)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsFrozen() and x:GetLevel()<=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  -- [の間] 【常】 【コンバート《青》】
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_ADD_PAY_COLOR)
  e3:SetRange(LOCATION_ENA)
  e3:SetValue(COLOR_BLUE)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e9)
end
