-- PR-Di006 Glory　Grow (ピース)
-- 【使用条件】【チーム】＜No Limit＞＆全員レベル１以上
-- あなたのレベル３のルリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【常】：【ダブルクラッシュ】
-- 【常】：対戦相手は【ガード】ができない。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.team(tp,"No Limit") end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and x:GetLevel()==3 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.GrantKeyword(e,tc,EFFECT_DOUBLE_CRUSH)  -- [まで] ターン終了時まで
    -- [まで] ターン終了時まで 그 루리그가 가진 【常】(그 루리그가 장에 있고 능력을 잃지 않은 동안)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetCode(EFFECT_CANNOT_GUARD)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetTargetRange(0,1)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
function s.team(tp,name)
  if not Duel.IsTeam(tp,name) then return false end
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
    if x:GetLevel()<1 then return false end
  end
  return true
end
