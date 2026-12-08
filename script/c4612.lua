-- WXDi-CP02-067 伊落マリー
-- 【常】：対戦相手のターンの間、あなたの場に他の＜ブルアカ＞のシグニがあるかぎり、このシグニは【シャドウ（レベル１）】を得る。
-- 【自】：あなたのターン終了時、あなたの他の＜ブルアカ＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは【シャドウ（レベル１）】を得る。
-- 【絆出】手札から＜ブルアカ＞のカードを２枚捨てる：あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local function sh1(e,from) return (from:IsSigni() or from:IsType(TYPE_LRIG)) and from:GetLevel()==1 end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local tp=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=tp
      and Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e1:SetValue(sh1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] 次の対戦相手のターン終了時まで
      local sh=Effect.CreateEffect(e:GetHandler())
      sh:SetType(EFFECT_TYPE_SINGLE)
      sh:SetCode(EFFECT_SHADOW)
      sh:SetValue(sh1)
      sh:SetReset(RESET_PHASE+PHASE_END,2)
      tc:RegisterEffect(sh)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetCost(aux.DiscardCost(2,ba))
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
