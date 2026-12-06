-- WX24-P1-069 コードアート　Sエーバー
-- 【自】：あなたがスペルを使用したとき、アップ状態のこのシグニをダウンしてもよい。そうした場合、カードを１枚引く。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트 발동은 사용이 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_USE_CARD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg,ep) return ep==tp and eg:GetFirst():IsType(TYPE_SPELL) end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and h:IsUp() and Duel.SelectYesNo(tp) then
      Duel.Down(h)
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
  end)
  c:RegisterEffect(e2)
end
