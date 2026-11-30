-- WXK11-017 羅植姫　リカブト
-- 【自】《ターン１回》：あなたのターンの間、対戦相手のシグニ１体が効果によって場を離れたとき、【エナチャージ１】をする。
-- 【自】：このシグニがアタックしたとき、あなたのシグニゾーンにあるカードの数以下のレベルを持つ対戦相手のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをトラッシュに置く。
-- ライフバースト：対戦相手のレベル３以下のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
-- 「あなたのシグニゾーンにあるカード」: 시그니와 그 아래·붙은 카드, 【トラップ】·【シード】. 【ウィルス】·【ゲート】는 카드가 아니다(FAQ 5)
function s.zone_cards(tp)
  local n=Duel.GetMatchingGroup(nil,tp,LOCATION_TRAP+LOCATION_SEED,0,nil):GetCount()
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
    n=n+1+x:GetUnderGroup():GetCount()+x:GetAcceCount()+(x:GetCharm() and 1 or 0)
  end
  return n
end
function s.initial_effect(c)
  -- 룰 처리의 바니시(파워 0 이하)·배치 바꾸기·【トラップ】로 만들기는 아니다(FAQ 2·3·4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r) local x=eg:GetFirst() return Duel.GetTurnPlayer()==tp and x:IsSigni() and x:GetPreviousControler()~=tp and r&REASON_EFFECT~=0 end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=s.zone_cards(tp)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=n end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) and aux.Discard(tp,1)>0 then
      Duel.SendToTrash(tc,REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
