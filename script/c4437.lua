-- WX26-P2-066 羅菌姫 エボラス
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] アタックフェイズの間、正面のシグニがバニッシュされる場合エナ代わりにトラッシュ
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetCondition(function() return Duel.GetPhase()==PHASE_ATTACK end)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetFrontCard() end)
  e1:SetValue(aux.REDIRECT.KILL_TO_TRASH)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(2)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      -- [の間] このターン、バニッシュされる場合エナ代わりにトラッシュ
      local rd=Effect.CreateEffect(e:GetHandler())
      rd:SetType(EFFECT_TYPE_SINGLE)
      rd:SetCode(EFFECT_MOVE_REDIRECT)
      rd:SetValue(aux.REDIRECT.KILL_TO_TRASH)
      rd:SetReset(RESET_PHASE+PHASE_END)
      tc:RegisterEffect(rd)
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if op==0 then
      local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,nil)
      if og:GetCount()>0 then
        local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if sc and sc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,sc,-15000) end
      end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
