-- WXDi-P07-084 コードメイズ　レースコース
-- 【出】《緑》：あなたのデッキの一番下のカードを公開する。そのカードを場に出すかトラッシュに置く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 낼 수 없으면(스펠·레벨·리미트·빈 존 없음) 트래시에(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{G}")
  e1:SetOperation(function(e,tp)
    local x=Duel.GetDeckbottomGroup(tp,1):GetFirst()
    if not x then return end
    Duel.RevealCards(Group.CreateGroup(x))
    if x:IsSigni() and Duel.SelectOption(tp,x,aux.STR.TO_FIELD,aux.STR.TO_TRASH)==0 and Duel.PutOnField(x,tp) then return end
    if x:IsLocation(LOCATION_MDECK) then Duel.SendToTrash(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}{C}") and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
