-- WXDi-P12-007 炎妖舞　花代・惨
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが《ディソナアイコン》の場合、あなたのシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、ターン終了時まで、それは【アサシン】か【ダブルクラッシュ】を得る。
-- 【起】《ターン１回》手札を１枚捨てる：カードを１枚引くか【エナチャージ１】をする。
-- 【起】エクシード４：対戦相手のライフクロス１枚をクラッシュする。
local s,id=GetID()
-- 「あなたの場にあるすべてのシグニが《ディソナアイコン》」: 1체 이상, 모두(WXDi-P12-009 FAQ 2)
function s.all(tp)
  local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not x:IsSetCard(SET_DISSONA) end,nil):GetCount()==0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.all(tp) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) then return end
    if not Duel.PayEna(tp,"{R}{C}") then return end
    local k=Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))
    aux.GrantKeyword(e,tc,k==0 and EFFECT_ASSASSIN or EFFECT_DOUBLE_CRUSH)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCost(aux.DiscardCost(1))
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
  -- 크러시라 【ルリグバリア】로 막지 못한다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetOperation(function(e,tp) Duel.Crush(1-tp,1) end)
  c:RegisterEffect(e3)
end
