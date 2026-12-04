-- WXDi-P07-050 夢限//メモリア
-- 【常】：【マルチエナ】
-- 【常】：このシグニは対戦相手の効果によって場から他の領域に移動しない。
-- 【起】エクシード４：他のすべてのシグニをトラッシュに置く。このターン、あなたは他のシグニを場に出せない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MULTI_ENA)
  e1:SetRange(LOCATION_ENA)
  c:RegisterEffect(e1)
  -- [の間] 【常】 파워 0 이하 룰 바니시는 막지 못한다(FAQ 2)
  aux.NoMoveByOpp(c,aux.Ability(id,1),LOCATION_SZONE,0)
  -- 장의 시그니만(FAQ 3). 이 시그니가 떠나도, 다시 나와도 「他の」(FAQ 4). 뒷면에서 앞면이 된 것도 룰 처리로 트래시(FAQ 5)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetExceedCost(4)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local fid=h:IsLocation(LOCATION_SZONE) and h:GetFieldID() or -1
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x~=h end,tp,LOCATION_SZONE,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    -- [の間] このターン
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_PLAY)
    e1:SetProperty(EFFECT_FLAG_RULE_TRASH)
    e1:SetTargetRange(0xFFFFFFF,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() and not (x:IsLocation(LOCATION_SZONE) and x:GetFieldID()==fid) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
