-- WXDi-P08-004 舞イ踊リ色紬 (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたの場に白のルリグがいる場合、対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- その後、あなたの場に赤のルリグがいる場合、あなたのレベル３以上のシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
-- その後、あなたの場に青のルリグがいる場合、対戦相手のルリグ１体を対象とし、それを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    if s.LrigColor(tp,COLOR_WHITE) then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
    if s.LrigColor(tp,COLOR_RED) then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=3 end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
      if tc then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
    end
    if s.LrigColor(tp,COLOR_BLUE) then
      local tc=Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst()
      if tc then Duel.Freeze(tc) end
    end
  end)
  c:RegisterEffect(e1)
end
-- 「あなたの場に…色のルリグがいる場合」
function s.LrigColor(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
