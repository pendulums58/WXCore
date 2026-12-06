-- WXDi-P14-025 ミルルン☆スレトゥン
-- 【出】：対戦相手のシグニ１体を対象とし、それをダウンする。このターンに対戦相手がスペルを使用していた場合、代わりにそれをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대가 이 턴에 스펠을 썼으면 다운은 고를 수 없고 바니시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetSpellsUsedCount(1-tp)>0 then Duel.Banish(tc) else Duel.Down(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
