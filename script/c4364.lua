-- WX26-P1-106 突貫
-- あなたの＜調理＞のシグニ１体を対象とし、ターン終了時まで、それは【ランサー（パワー8000以下のシグニ）】を得る。それに【アクセ】が付いている場合、代わりにターン終了時まで、それは【ランサー（パワー10000以下のシグニ）】を得る。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0, RACE_CHOURI) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      local lim=tc:IsAcce() and 10000 or 8000
      -- [まで] ターン終了時まで【ランサー】を得る
      local l=Effect.CreateEffect(e:GetHandler())
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LANCER)
      l:SetValue(function(e2,x) return x:GetPower()<=lim end)
      l:SetReset(RESET_PHASE+PHASE_END)
      tc:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,nil)
    if eg:GetCount()>0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
      if tc and tc:IsLocation(LOCATION_ENA) then
        local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
        if m==0 then Duel.SendToHand(tc,REASON_EFFECT)
        else Duel.PutOnField(tc,tp) end
      end
    end
  end)
  c:RegisterEffect(lb)
end
