-- WXDi-P14-041 幻怪姫　ドーナ//フェゾーネ
-- 【常】：対戦相手のターンの間、このシグニは覚醒状態であるかぎり、【シャドウ】を得る。
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュからシグニ１枚を対象とし、《無》《無》を支払ってもよい。そうした場合、それを手札に加える。
-- 【出】アップ状態のルリグ２体をダウンする：このシグニは覚醒する。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and e:GetHandler():IsAwakened() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}{C}") and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsUp,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_COST)
  end)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Awaken(h) end
  end)
  c:RegisterEffect(e3)

  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_SZONE)
  e4:SetCountLimit(1)
  e4:SetCoinCost(2)
  e4:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e4)
end
