-- WXDi-CP01-051 コード２４３４　セレン 龍月
-- 【出】《黒》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。あなたのトラッシュに＜バーチャル＞のシグニが１０枚以上ある場合、代わりにターン終了時まで、それのパワーを－10000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
function s.initial_effect(c)
  -- 코스트로 낸 카드도 센다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.AddPower(e,tc,(Duel.GetMatchingGroup(virtual,tp,LOCATION_TRASH,0,nil):GetCount()>=10) and -10000 or -8000)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
