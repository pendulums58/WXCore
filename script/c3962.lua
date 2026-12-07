-- WX25-P1-105 幻怪　リーパー
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたがアーツを使用していた場合、あなたのエナゾーンから＜怪異＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【アサシン（パワー5000以下のシグニ）】を得る。
-- （【アサシン（パワー5000以下のシグニ）】を持つシグニがアタックすると、正面のシグニがパワー5000以下の場合、バトルをせず対戦相手にダメージを与える）
local s,id=GetID()
function s.initial_effect(c)
  local a1=Effect.CreateEffect(c)
  a1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  a1:SetDescription(aux.Ability(id,0))
  a1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  a1:SetRange(LOCATION_SIGNI)
  a1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetArtsUsedCount(tp)>0 end)
  a1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KAII),tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)==0 then return end
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで 【アサシン（パワー5000以下のシグニ）】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=5000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(a1)
end
