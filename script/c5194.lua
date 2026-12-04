-- WXDi-P05-001 RED　ZONE (ピース)
-- 【使用条件】あなたの場に赤のルリグが２体以上いる
-- あなたの赤のシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。手札を３枚まで捨て、この方法で捨てた枚数に２を加えた枚数のカードを引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_RED) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end)
  -- 시그니가 없어도, 0장 버려도 2장 뽑는다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if tc then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
    local g=Duel.SelectDiscard(tp,0,3)
    local n=g:GetCount()>0 and Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD) or 0
    Duel.Draw(tp,n+2)
  end)
  c:RegisterEffect(e1)
end
