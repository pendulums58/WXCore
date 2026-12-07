-- WX25-P1-111 クロック・スパイラル
-- あなたの＜怪異＞のシグニ１体を対象とし、ターン終了時まで、それは【アサシン（パワー8000以下のシグニ）】か「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KAII),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      -- [まで] ターン終了時まで 【アサシン（パワー8000以下のシグニ）】(FAQ 1)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_ASSASSIN)
      e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=8000 end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(e1)
      return
    end
    -- [まで] ターン終了時まで 얻은 【自】
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,1))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(function(e2)
      local t=Duel.GetFirstTarget()
      if t and t:IsRelateToEffect(e2) then aux.AddPower(e2,t,-8000) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.AddPower(e,tc,-15000)
  end)
  c:RegisterEffect(lb)
end
