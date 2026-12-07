-- WX25-P2-084 蒼将　オウキ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①あなたの場に他の＜武勇＞のシグニがある場合、対戦相手のシグニを２体まで対象とし、それらを凍結する。
-- ②あなたのエナゾーンから＜武勇＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【アサシン（凍結状態のパワー3000以下のシグニ）】を得る。
local s,id=GetID()
local buyu=aux.ClassFilter(0,RACE_BUYU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 and Duel.GetMatchingGroup(buyu,tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 then
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Freeze(x) end end
      return
    end
    local h=e:GetHandler()
    local ena=Duel.GetMatchingGroup(buyu,tp,LOCATION_ENA,0,nil)
    if ena:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_EFFECT)
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで (FAQ 1)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:IsFrozen() and x:GetPower()<=3000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
