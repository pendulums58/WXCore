-- WX26-P1-101 コードイート　ピーチタルト
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンから＜調理＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【ランサー（パワー5000以下のシグニ）】を得る。このシグニに【アクセ】が付いている場合、代わりにターン終了時まで、このシグニは【ランサー（パワー8000以下のシグニ）】を得る。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_CHOURI) end,tp,LOCATION_ENA,0,nil)
    if eg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local sg=Duel.SelectCards(tp,eg,1,1)
      if sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_EFFECT) then
        local lim=h:IsAcce() and 8000 or 5000
        -- [まで] ターン終了時まで【ランサー】を得る
        local l=Effect.CreateEffect(h)
        l:SetType(EFFECT_TYPE_SINGLE)
        l:SetCode(EFFECT_LANCER)
        l:SetValue(function(e2,x) return x:GetPower()<=lim end)
        l:SetReset(RESET_PHASE+PHASE_END)
        h:RegisterEffect(l)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e2)
end
