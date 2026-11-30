-- WXDi-P00-004 フューチャー・コード (ピース)
-- 【使用条件】あなたの場に緑のルリグがいる
-- あなたのパワー１５０００以上のシグニを２体まで対象とし、ターン終了時まで、それらは【ランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_GREEN) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=15000 end,tp,LOCATION_SZONE,0,0,2,nil)
  end)
  -- 파워는 대상으로 할 때만 본다. 나중에 내려가도 【ランサー】는 남는다(FAQ 2)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then aux.GrantKeyword(e,x,EFFECT_LANCER) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
