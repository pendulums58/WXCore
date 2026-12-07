-- WX25-P3-065 幻竜姫　バハムート
-- 【常】：あなたの場に《真・遊月・参》がいるかぎり、このシグニは【シャドウ（レベル３以上のシグニ）】を得る。
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンに＜龍獣＞のシグニが４枚以上ある場合、《赤》《緑》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
-- （【アサシン】を持つシグニがアタックすると正面のシグニとバトルをせず対戦相手にダメージを与える）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(function(x) return x:IsCardName(4105) end,e:GetHandlerPlayer(),LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e1:SetValue(function(e,x) return x and x:IsSigni() and x:GetLevel()>=3 end)
  c:RegisterEffect(e1)
  -- 내고 나서 3장이 돼도 얻는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_ENA,0,nil):GetCount()>=4
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_ENA,0,nil):GetCount()<4 then return end
    if h:IsLocation(LOCATION_SIGNI) and Duel.CanPayEna(tp,"{R}{G}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{G}") then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end
  end)
  c:RegisterEffect(e2)
end
