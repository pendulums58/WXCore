-- WX25-CP1-081 狐坂ワカモ(水着)
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンから＜ブルアカ＞のカード２枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【ランサー（パワー10000以下のシグニ）】と「【自】：このシグニがシグニ１体とバトルしたとき、ターン終了時まで、そのシグニは能力を失う。」を得る。
-- 【絆常】：このシグニのパワーは＋4000される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function ena_pay(tp,n)
  local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
  if g:GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT)==n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or not ena_pay(tp,2) or not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LANCER)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=10000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
    -- 배틀이 정해졌을 때 발동해 처리한 뒤 실제로 배틀한다(FAQ 1)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_BATTLE)
    g:SetOperation(function(e2)
      local x=Duel.GetBattleOpponent()
      if not (x and x:IsLocation(LOCATION_SIGNI)) then return end
      local e1=Effect.CreateEffect(e2:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(4000)
  c:RegisterEffect(eb)
end
