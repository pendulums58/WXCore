-- WXDi-P13-071 コードメイズ　オオカソ//ディソナ
-- 【常】：対戦相手の凍結状態のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにデッキの一番下に置かれる。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대의 동결 시그니가 이 시그니와의 배틀로 바니시되면 덱 맨 아래로. 바니시는 일어나 「バニッシュされたとき」는 발동한다(FAQ 1).
  -- 근사: 다른 대체와 겹치면 바니시되는 쪽이 고르지 않고 카드에 걸린 것 중 먼저 등록된 것을 쓴다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsFrozen() end)
  e1:SetValue(function(e,x,from,to,r)
    if r&REASON_BATTLE~=0 and aux.REDIRECT.KILL_TO_TRASH(e,x,from,to,r) then return LOCATION_MDECK,true end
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
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc,REASON_EFFECT)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
