-- WX25-CP1-072 河和シズコ(水着)
-- 【自】：あなたのターン終了時、次の対戦相手のターン終了時まで、あなたのすべての＜ブルアカ＞のシグニのパワーを＋2000する。
-- 【絆常】：【シャドウ（パワー8000以下のシグニ）】
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンから＜ブルアカ＞のシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    -- [まで] 次の対戦相手のターン終了時まで
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_SZONE,0,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(2000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_SHADOW)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(function(e,x) return x~=nil and x:IsSigni() and x:GetPower()<=8000 end)
  c:RegisterEffect(eb)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.CanPutAll(Group.CreateGroup(x),tp) and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then Duel.PutOnField(x,tp) else Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e3)
end
