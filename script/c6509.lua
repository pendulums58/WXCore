-- WXK04-053 ＭＯＵＮＴＡＩＮ　ＩＣＥ
-- あなたの＜調理＞のシグニ１体を対象とし、それは場にあるかぎり、「【常】：このシグニには好きな枚数の【アクセ】を付けることができる。」を得る。（ターンが終了しても能力を得たままである）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_CHOURI),tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [の間] 장에 있는 동안(리셋 없음: 장을 떠나면 새 객체)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EFFECT_ACCE_LIMIT)
    e1:SetValue(0)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
end
