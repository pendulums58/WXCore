-- WXDi-P10-001 玩具行進曲 (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたのセンタールリグがレベル３以上の場合、ターン終了時まで、あなたのすべてのシグニは「【自】：このシグニがアタックしたとき、このシグニをアップし、ターン終了時まで、このシグニは能力を失う。 」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 쓸 때의 센터 레벨, 그때 장에 있는 시그니만(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not (lc and lc:GetLevel()>=3) then return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
      -- [まで] ターン終了時まで
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Ability(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2)
        local h=e2:GetHandler()
        if not h:IsLocation(LOCATION_SZONE) then return end
        Duel.Up(h)
        local e3=Effect.CreateEffect(h)
        e3:SetType(EFFECT_TYPE_SINGLE)
        e3:SetCode(EFFECT_LOSE_ABILITY)
        e3:SetReset(RESET_PHASE+PHASE_END)
        h:RegisterEffect(e3)
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end
