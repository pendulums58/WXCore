-- WXDi-CP02-078 飛鳥馬トキ
-- 【起】《ターン１回》手札から＜ブルアカ＞のカードを１枚捨てる：次の対戦相手のターン終了時まで、このシグニのパワーを＋5000し、このシグニは「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、《青》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。」を得る。
-- 【絆自】：あなたのアタックフェイズ開始時、手札を１枚捨ててもよい。そうした場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCost(aux.DiscardCost(1,ba))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    aux.AddPower(e,h,5000,RESET_PHASE+PHASE_END,2)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCondition(function(e2,tp2)
      return Duel.CanPayEna(tp2,"{U}")
        and Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp2,0,LOCATION_SIGNI,nil):GetCount()>0
    end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(function(e2,tp2)
      if not Duel.PayEna(tp2,"{U}") then return end
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then aux.AddPower(e2,tc,-5000) end -- [まで]
    end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=1 end))
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<1 then return end
    aux.Discard(tp,1)
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
end
