-- WXDi-P05-055 幻獣　バーファ
-- 【常】：あなたの場に《幻獣神　バッファロー》があるかぎり、このシグニのパワーは＋7000される。
-- 【出】：ターン終了時まで、このシグニのパワーをあなたの場にいるルリグのレベルの合計１につき＋1000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsCardName(5008) end,e:GetHandlerPlayer(),LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e1:SetValue(7000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local n=s.LrigLevelSum(tp)
    if h:IsLocation(LOCATION_SZONE) and n>0 then aux.AddPower(e,h,1000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
-- 「あなたの場にいるルリグのレベルの合計」
function s.LrigLevelSum(tp)
  local n=0
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do n=n+x:GetLevel() end
  return n
end
