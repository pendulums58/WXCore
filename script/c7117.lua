-- WXK11-046 爆砲　アヤボン
-- 【常】：あなたのルリグトラッシュにカードが７枚以上あるかぎり、このシグニのパワーは＋5000される。
-- 【自】：このシグニの正面のシグニがバニッシュされたとき、《黒》《無》を支払ってもよい。そうした場合、このシグニをアップする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_LTRASH,0,nil):GetCount()>=7 end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  -- 이 시그니의 어택으로 배틀에서 바니시돼도(FAQ 1). 정면은 떠나기 직전의 존으로 본다
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg)
    local z=eg:GetFirst():GetPreviousZone()
    return z and e:GetHandler():GetZone() and Duel.GetFrontZone(e:GetHandler():GetZone())==z
  end)
  e2:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{B}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}{C}") then Duel.Up(e:GetHandler()) end
  end)
  c:RegisterEffect(e2)
end
