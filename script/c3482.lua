-- WX24-P2-072 コードメイズ　アカレンガ
-- 【自】《自分ターン》《ターン１回》：対戦相手のシグニ１体がこのシグニの正面に配置されたとき、そのシグニのパワーが3000以下の場合、そのシグニをバニッシュする。
-- ライフバースト：対戦相手のパワー12000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
s.turn={}  -- 객체 번호 → 발동한 턴(나오기·옮기기 두 사건이 《ターン１回》를 같이 쓴다)
function s.initial_effect(c)
  -- 이 시그니가 나중에 나와 정면이 된 것은 아니다. 파워가 커도 발동은 한다(FAQ 1·2)
  for _,code in ipairs{EVENT_ON_PLAY,EVENT_SIGNI_MOVED} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SIGNI)
    e1:SetCondition(function(e,tp,eg)
      local h,x=e:GetHandler(),eg:GetFirst()
      if Duel.GetTurnPlayer()~=tp or s.turn[h:GetFieldID()]==Duel.GetTurnCount() or not x or x==h then return false end
      return x:GetControler()~=tp and x:IsLocation(LOCATION_SIGNI) and h:GetFrontCard()==x
    end)
    e1:SetOperation(function(e,tp,eg)
      local h,x=e:GetHandler(),eg:GetFirst()
      if s.turn[h:GetFieldID()]==Duel.GetTurnCount() then return end
      s.turn[h:GetFieldID()]=Duel.GetTurnCount()
      if x and x:IsLocation(LOCATION_SIGNI) and x:GetPower()<=3000 then Duel.Banish(x) end
    end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(12000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
