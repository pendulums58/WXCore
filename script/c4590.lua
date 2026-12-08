-- WXDi-CP02-043 十六夜ノノミ(水着)
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《緑》《無》《無》：対戦相手のシグニ１体を対象とし、このターン終了時、それをバニッシュする。
-- 【絆出】：【エナチャージ１】をする。その後、あなたのエナゾーンから＜ブルアカ＞のカードを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{G}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local d=Effect.CreateEffect(e:GetHandler())
    d:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    d:SetDescription(aux.Ability(id,1))
    d:SetCode(EVENT_TURN_END)
    d:SetRange(LOCATION_SZONE)
    d:SetCountLimit(1)
    d:SetReset(RESET_PHASE+PHASE_END)
    d:SetOperation(function(e2)
      local h=e2:GetHandler()
      if h:IsLocation(LOCATION_SZONE) then Duel.Banish(h) end
    end)
    tc:RegisterEffect(d)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 then Duel.SendToHand(Duel.SelectCards(tp,g,0,1)) end
  end)
  c:RegisterEffect(e3)
end
