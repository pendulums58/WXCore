-- WXDi-P08-044 翠将姫　ヒデヨシ
-- 【常】：対戦相手のシグニの【自】【出】【起】能力が発動する場合、このシグニの下からカード２枚をトラッシュに置いてもよい。そうした場合、代わりに発動したその能力は何もしない。
-- 【常】：このシグニが対戦相手の効果によって場を離れる場合、代わりにこのシグニの下からカード２枚をトラッシュに置いてもよい。そうした場合、このシグニをダウンする。
-- 【出】：あなたのエナゾーンからカードを４枚までこのシグニの下に置く。
local s,id=GetID()
-- 「代わりにこのシグニの下からカード２枚をトラッシュに置いてもよい。そうした場合、このシグニをダウンする」
aux.LEAVE_GUARD_OPS[id]=function(ge,x)
  local h=ge:GetHandler()
  Duel.SendToTrash(Duel.SelectCards(h:GetControler(),h:GetUnderGroup(),2,2),REASON_EFFECT)
  Duel.Down(h)
end
function s.initial_effect(c)
  -- [の間] 【常】 코스트를 낸 뒤 정한다(FAQ 1). 《ターン１回》는 쓴 것으로 센다(FAQ 2). 아래가 1장이면 쓸 수 없다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ABILITY_VETO)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local u=e:GetHandler():GetUnderGroup()
    if chk==0 then return u:GetCount()>=2 end
    Duel.SendToTrash(Duel.SelectCards(tp,u,2,2),REASON_COST)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 다운 상태여도 쓴다(FAQ 4). 파워 0 룰 바니시는 아니다(FAQ 5)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_LEAVE_GUARD)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return e:GetHandler():GetUnderGroup():GetCount()>=2 end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not h:IsLocation(LOCATION_SZONE) then return end
    local sg=Duel.SelectCards(tp,g,0,4)
    if sg:GetCount()>0 then Duel.PutUnder(h,sg) end
  end)
  c:RegisterEffect(e3)
end
