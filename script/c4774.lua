-- WXDi-D06-012 コードメイズ　クマボク
-- 【自】：対戦相手のシグニ１体がアタックしたとき、その正面にシグニがない場合、このシグニをアタックしたそのシグニの正面に配置してもよい。
-- 【自】：場にあるこのシグニが他のシグニゾーンに移動したとき、《無》《無》を支払ってもよい。そうした場合、このシグニとあなたのエナゾーンにあるシグニ１枚の場所を入れ替える。（それの【出】能力は発動する）
local s,id=GetID()
local ZONES={"signi_left","signi_center","signi_right"}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg)
    local a=eg:GetFirst()
    return a and a:GetControler()~=tp and a:IsSigni() and a:GetFrontCard()==nil
  end)
  e1:SetOperation(function(e,tp,eg)
    local a,h=eg:GetFirst(),e:GetHandler()
    if not (h:IsLocation(LOCATION_SIGNI) and a:IsLocation(LOCATION_SIGNI)) then return end
    local z=Duel.GetFrontZone(a:GetZone())
    if z and a:GetFrontCard()==nil and Duel.SelectYesNo(tp) then Duel.MoveSigni(h,z) end
  end)
  c:RegisterEffect(e1)
  -- 위 능력으로 옮겨도 발동하고, 엔트리 시그니의 【出】 뒤에 배틀한다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_SIGNI_MOVED)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local ena=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
    if not h:IsLocation(LOCATION_SIGNI) or ena:GetCount()==0 then return end
    if not (Duel.CanPayEna(tp,"{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}{C}")) then return end
    ena=ena:Filter(function(x) return x:IsLocation(LOCATION_ENA) end,nil)
    local x=Duel.SelectCards(tp,ena,1,1):GetFirst()
    if not x then return end
    local zone
    for _,n in ipairs(ZONES) do if h:IsInZone(n) then zone=n end end
    Duel.SendToEna(h)
    if zone then Duel.PutOnField(x,tp,false,false,false,zone) end
  end)
  c:RegisterEffect(e2)
end
