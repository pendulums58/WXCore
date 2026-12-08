-- WX26-P1-092 中罠　スキミング
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、あなたのエナゾーンから＜トリック＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、それのパワーを－3000する。このシグニと同じシグニゾーンに【マジックボックス】がある場合、代わりにターン終了時まで、それのパワーを－5000する。
-- 【起】《ターン１回》《コインアイコン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_TRICK) end,tp,LOCATION_ENA,0,nil)
    if eg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local sg=Duel.SelectCards(tp,eg,1,1)
      if sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_EFFECT) then
        local h=e:GetHandler()
        local val=(h:IsLocation(LOCATION_SZONE) and Duel.GetMagicBox(h:GetZone())) and -5000 or -3000
        aux.AddPower(e,tc,val)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-2000) end
  end)
  c:RegisterEffect(e2)
end
