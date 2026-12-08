-- WXDi-CP02-052 聖園ミカ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、対戦相手のパワー8000以下のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、以下の２つから１つを選ぶ。
-- ①対戦相手のライフクロスが３枚以下の場合、それを手札に戻す。
-- ②対戦相手のライフクロスが４枚以上ある場合、それをトラッシュに置く。
-- 【絆出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local function all_ba(tp)
  local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not ba(x) end,nil):GetCount()==0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and all_ba(tp)
      and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=1
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<1 then return end
    aux.Discard(tp,1)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lc=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LIFE,0,nil):GetCount()
    if lc<=3 then Duel.SendToHand(tc)
    else Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local l=Effect.CreateEffect(e:GetHandler())
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LOSE_ABILITY)
      l:SetReset(RESET_PHASE+PHASE_END)
      tc:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e2)
end
