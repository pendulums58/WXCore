-- WXDi-P02-052 コードメイズ　シンフォーズ
-- 【自】：対戦相手のシグニ１体がアタックしたとき、その正面にシグニがない場合、このシグニをアタックしたそのシグニの正面に配置してもよい。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 옮기면 그 시그니와 배틀한다(FAQ 1). 상대의 「アタックしたとき」가 먼저 처리된 뒤 비었으면 옮길 수 있다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:GetControler()~=tp and x:IsSigni() end)
  e1:SetOperation(function(e,tp,eg)
    local a,h=eg:GetFirst(),e:GetHandler()
    if not (a:IsLocation(LOCATION_SZONE) and h:IsLocation(LOCATION_SZONE)) then return end
    local z=Duel.GetFrontZone(a:GetZone())
    if not z or a:GetFrontCard() or s.occupied(tp,z) or not Duel.SelectYesNo(tp) then return end
    Duel.MoveSigni(h,z)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 대상이 없어도 뽑는다(FAQ 2)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
function s.occupied(tp,z)
  return Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,LOCATION_SZONE+LOCATION_SEED+LOCATION_TRAP,0,nil):GetCount()>0
end
