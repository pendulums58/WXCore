-- WX25-P3-057 コードハート　Oイルヒーター
-- 【常】：このシグニが覚醒状態であるかぎり、このシグニは【アサシン】と「【常】：このシグニのアタックは対戦相手の効果によって無効にならない。」と「【自】：あなたのターン終了時、このシグニをバニッシュする。」を得る。
-- 【自】：あなたのアタックフェイズ開始時、あなたの手札が０枚の場合、《赤》を支払ってもよい。そうした場合、このシグニは覚醒する。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②カードを１枚引く。
local s,id=GetID()
local function awake(e) return e:GetHandler():IsAwakened() end
function s.initial_effect(c)
  -- [の間] 【常】 覚醒状態인 동안. 「アタックできない」 등은 막지 못한다(FAQ 2)
  for _,code in ipairs{EFFECT_ASSASSIN,EFFECT_NO_ATTACK_NEGATE} do
    local e0=Effect.CreateEffect(c)
    e0:SetType(EFFECT_TYPE_SINGLE)
    e0:SetDescription(aux.Ability(id,0))
    e0:SetCode(code)
    e0:SetRange(LOCATION_SIGNI)
    e0:SetCondition(awake)
    c:RegisterEffect(e0)
  end
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetAbilityType(ABILITY_CONTINUOUS)  -- 【常】이 주는 능력이라 【常】 분류
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and awake(e) end)
  e1:SetOperation(function(e) local h=e:GetHandler() if h:IsLocation(LOCATION_SIGNI) then Duel.Banish(h) end end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}") then Duel.Awaken(h) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e3)
end
