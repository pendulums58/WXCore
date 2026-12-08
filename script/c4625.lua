-- WXDi-CP02-080 才羽モモイ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、手札を１枚捨ててもよい。そうした場合、以下の２つから１つを選ぶ。①対戦相手は手札を１枚捨てる。②あなたの場に《才羽ミドリ》がある場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。対戦相手は手札を１枚捨てる。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local function all_ba(tp)
  local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not ba(x) end,nil):GetCount()==0
end
local MIDORI=4626
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and all_ba(tp) and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=1
  end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<1 then return end
    aux.Discard(tp,1)
    local has_midori=Duel.GetMatchingGroup(function(x) return x:IsCardName(MIDORI) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
    local op=has_midori and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)) or 0
    if op==0 then
      aux.Discard(1-tp,1)
    else
      local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
      if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD) end
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(4000)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) Duel.Freeze(tc) end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(lb)
end
