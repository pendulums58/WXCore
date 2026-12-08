-- WX26-P1-098 コードイート　タコス
-- 【自】：このシグニがアタックしたとき、このシグニの下にある＜調理＞のシグニを１枚まで対象とし、それをエナゾーンに置く。
-- 【出】：あなたのデッキの一番上のカードをこのシグニの下に置く。
-- 【起】《コインアイコン》：ターン終了時まで、このシグニは【ランサー（パワー2000以下のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local ug=h:GetUnderGroup():Filter(function(x) return x:IsSigni() and x:IsClass(0, RACE_CHOURI) end,nil)
    if ug:GetCount()>0 then
      local tc=Duel.SelectCards(tp,ug,0,1):GetFirst()
      if tc then Duel.SendToEna(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local top=Duel.GetDecktopGroup(tp,1):GetFirst()
    if h:IsLocation(LOCATION_SZONE) and top then Duel.PutUnder(h,top) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCoinCost(1)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【ランサー（パワー2000以下のシグニ）】を得る
      local l=Effect.CreateEffect(h)
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LANCER)
      l:SetValue(function(e2,x) return x:GetPower()<=2000 end)
      l:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e3)
end
