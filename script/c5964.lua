-- WXDi-P16-008 扉の俯瞰者　タウィル＝トレ
-- 【常】：あなたの白のシグニのパワーを＋1000する。
-- 【出】：あなたのデッキの上からカードを４枚見る。その中からカードを１枚まで手札に加え、カードを１枚までトラッシュに置き、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ゲーム１回》《白×0》：対戦相手のシグニ１体を対象とし、あなたのトラッシュから白のカード７枚をデッキに加えてシャッフルする。そうした場合、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end)
  e1:SetValue(1000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local h=Duel.SelectCards(tp,g,0,1)
    if h:GetCount()>0 then Duel.SendToHand(h) end
    local t=Duel.SelectCards(tp,g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil),0,1)
    if t:GetCount()>0 then Duel.SendToTrash(t,REASON_EFFECT) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  -- 하양 카드가 7장 없으면 1장도 넣지 않는다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_TRASH,0,nil)
    if g:GetCount()<7 then return end
    Duel.SendToDeckShuffle(Duel.SelectCards(tp,g,7,7),tp)
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
