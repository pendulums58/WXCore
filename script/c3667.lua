-- WX24-P4-087 コードメイズ　チェイテ
-- 【自】《ターン１回》：対戦相手のシグニ１体がこのシグニの正面に配置されたとき、このターン、そのシグニがバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 정면에 나오거나 옮겨 왔을 때. 이 시그니가 나중에 나온 것은 아니다(FAQ 1). 두 이벤트가 《ターン１回》를 같이 쓴다
  local used=-1
  for _,code in ipairs{EVENT_ON_PLAY,EVENT_SIGNI_MOVED} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SIGNI)
    e1:SetCondition(function(e,tp,eg)
      local h=e:GetHandler()
      if used==Duel.GetTurnCount() or eg:IsContains(h) then return false end
      local f=Duel.GetFrontZone(h:GetZone())
      return eg:Filter(function(x) return x:GetControler()~=tp and x:IsSigni() and x:GetZone()==f end,nil):GetCount()>0
    end)
    e1:SetOperation(function(e,tp,eg)
      used=Duel.GetTurnCount()
      local f=Duel.GetFrontZone(e:GetHandler():GetZone())
      local x=eg:Filter(function(y) return y:GetControler()~=tp and y:IsSigni() and y:GetZone()==f end,nil):GetFirst()
      -- [まで] 「このターン」 그 시그니
      if x and x:IsLocation(LOCATION_SIGNI) then aux.GrantRedirect(e,x,aux.REDIRECT.BANISH_TO_TRASH) end
    end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then aux.AddPower(e,tc,-12000) end
  end)
  c:RegisterEffect(e2)
end
