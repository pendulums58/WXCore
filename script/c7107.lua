-- WXK11-036 魚英の教授　Ｄｒ．デメニ
-- 【自】：あなたのライフバーストが発動したとき、対戦相手のシグニ１体を対象とし、それをダウンし凍結する。
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番下のカードをトラッシュに置いてもよい。この方法であなたのセンタールリグのレベル以下のシグニがトラッシュに置かれた場合、それのライフバーストをチェックゾーンにあるかのように発動させてもよい。（それが【ライフバースト】を持たない場合、ライフバーストは発動しない）
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트를 다 처리한 뒤 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LIFEBURST)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep) return ep==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
  end)
  c:RegisterEffect(e1)
  -- 발동한 뒤에도 트래시에 남는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetDeckbottomGroup(tp,1):GetFirst()
    if not x or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(x,REASON_EFFECT)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if x:IsLocation(LOCATION_TRASH) and x:IsSigni() and lc and x:GetLevel()<=lc:GetLevel() and x:IsLifeBurst() and Duel.SelectYesNo(tp) then
      Duel.FireLifeBurst(x,tp)
    end
  end)
  c:RegisterEffect(e2)
end
