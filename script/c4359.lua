-- WX26-P1-100 小罠　ビックリバコ
-- 【常】《自分ターン》：このシグニと同じシグニゾーンに【マジックボックス】があるかぎり、このシグニのパワーは＋3000される。
-- 【出】エナゾーンから＜トリック＞のシグニ１枚をトラッシュに置く：ターン終了時まで、このシグニは【ランサー（パワー5000以下のシグニ）】を得る。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 自分ターン、同じシグニゾーンに【マジックボックス】があるかぎり、パワー＋3000
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local h=e:GetHandler()
    return (Duel.GetTurnPlayer()==e:GetHandlerPlayer()) and h:IsLocation(LOCATION_SZONE) and Duel.GetMagicBox(h:GetZone())~=nil
  end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_TRICK) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return eg:GetCount()>0 end
    local sg=Duel.SelectCards(tp,eg,1,1)
    return sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_COST)
  end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【ランサー（パワー5000以下のシグニ）】を得る
      local l=Effect.CreateEffect(h)
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LANCER)
      l:SetValue(function(e2,x) return x:GetPower()<=5000 end)
      l:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCoinCost(2)
  e3:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e3)
end
