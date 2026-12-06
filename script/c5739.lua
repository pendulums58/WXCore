-- WXDi-P13-048 紅天姫　テッペン//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの手札が１枚以下の場合、【エナチャージ１】をする。
-- 【自】：このシグニがアタックしたとき、あなたの場に《王手の一歩　ヒラナ》がいる場合、あなたのエナゾーンから《ディソナアイコン》のカード３枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<=1 end)
  e1:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(5702) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA,0,nil)
    if g:GetCount()<3 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,3,3),REASON_EFFECT)==3 and h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(aux.BanishPowerTarget(10000))
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
