-- WX25-CP1-060 宇沢レイサ
-- 【常】《相手ターン》：対戦相手は、能力か効果で対象を選ぶ際、可能ならばこのシグニを対象とする。
-- 【自】《相手ターン》：このシグニが対戦相手の、能力か効果の対象になったとき、あなたの場に他の＜ブルアカ＞のシグニがある場合、このシグニを裏向きにし、表向きにする。ターン終了時まで、この方法で表向きになったシグニは【自】能力を失う。
-- 【絆常】《相手ターン》：このシグニのパワーは＋5000される。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に他の＜ブルアカ＞のシグニがある場合」
local function other_ba(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0 end
function s.initial_effect(c)
  -- [の間] 【常】《相手ターン》 「１体まで」면 고르지 않아도 되고, 2체면 하나는 이 시그니(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MUST_TARGET)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetValue(1)  -- 시그니가 아닌 능력·효과도
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e1)
  -- 대상으로 한 효과가 처리된 뒤 발동한다. 그때 장에 없으면 아무 일도 없다(FAQ 3).
  -- 다른 시그니가 되어 받던 효과·파워 수정이 없어진다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TARGETED)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return Duel.GetTurnPlayer()~=tp and rp~=tp and eg:IsContains(e:GetHandler()) end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SIGNI) and other_ba(e,tp) and Duel.Reface(h)) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_DISABLE_ABILITY)
    e1:SetValue(ABILITY_AUTO)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,2))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  eb:SetValue(5000)
  c:RegisterEffect(eb)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e4)
end
