-- WXEX2-76 幻蟲　ナナフシ
-- 【自】《ターン１回》：対戦相手のシグニ１体が場に出たとき、対戦相手は自分のデッキの一番上のカードをそのシグニの【チャーム】にする。
-- 【自】：このシグニがバトルによって【チャーム】が付いている対戦相手のシグニをバニッシュしたとき、対戦相手のライフクロス１枚をクラッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 「効果を受けない」 시그니에도 붙일 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) return eg:Filter(function(x) return x:IsSigni() and x:GetControler()~=tp end,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:Filter(function(w) return w:IsSigni() and w:GetControler()~=tp and w:IsLocation(LOCATION_SZONE) end,nil):GetFirst()
    local top=Duel.GetDecktopGroup(1-tp,1):GetFirst()
    if x and top and not x:GetCharm() then Duel.Charm(top,x) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:GetOwner()~=tp and x:GetCharm()~=nil
  end)
  e2:SetOperation(function(e,tp) Duel.Crush(1-tp,1) end)
  c:RegisterEffect(e2)
end
