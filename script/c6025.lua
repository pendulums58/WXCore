-- WXDi-P16-087 羅石　H・マイク
-- 【チーム】＜No Limit＞
-- 【チーム出】：カードを２枚引き、手札を２枚捨てる。その後、この方法で捨てたシグニのレベルの合計が３以下の場合、次の対戦相手のターン終了時まで、このシグニのパワーを＋5000する。レベルの合計が４以上の場合、対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【常】：あなたの場に＜No Limit＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"No Limit") end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local n=math.min(2,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount())
    local lv=0
    if n>0 then
      local g=Duel.SelectDiscard(tp,n,n)
      for x in g:Iter() do if x:IsSigni() then lv=lv+x:GetLevel() end end
      Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
    end
    local h=e:GetHandler()
    if lv<=3 then
      if h:IsLocation(LOCATION_SZONE) then
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_UPDATE_POWER)
        e1:SetValue(5000)
        e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
        h:GrantEffect(e1)
      end
    else
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,2000) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CHANGE_COLOR)
  e2:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e2:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"No Limit") end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
end
