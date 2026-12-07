-- WX25-CP1-079 池倉マリナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜ブルアカ＞のシグニがある場合、《緑》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【ランサー（パワー8000以下のシグニ）】と「【常】：このシグニはパワーが1000以下であるかぎり、バニッシュされない。」を得る。
-- 【絆自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、【エナチャージ１】をする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に他の＜ブルアカ＞のシグニがある場合」
local function other_ba(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and other_ba(e,tp) end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or not Duel.CanPayEna(tp,"{G}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}") then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LANCER)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=8000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
    -- 파워 0 이하여도 바니시되지 않고 남는다. 마이너스와 같이 끝나면 원래 파워로(FAQ 2)
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetDescription(aux.Stringid(id,0))
    e2:SetCode(EFFECT_NO_MOVE)
    e2:SetRange(LOCATION_SIGNI)
    e2:SetValue(function(e3,x,to,r) return r&REASON_BANISH~=0 and x:GetPower()<=1000 end)
    e2:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e2)
  end)
  c:RegisterEffect(e1)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EVENT_CRUSHED)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCountLimit(1)
  eb:SetCondition(aux.BondCon(function(e,tp,eg,ep) return ep~=tp and Duel.GetCrusher()==e:GetHandler() end))
  eb:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(eb)
end
