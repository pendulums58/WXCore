-- WX09-032 幻獣　コサキ
-- 【常】：あなたが《緑》《緑》《緑》か《緑》《緑》を支払う際、代わりにあなたのエナゾーンからカード名に《オサキ》を含むカード１枚をトラッシュに置いてもよい。（この能力で《無》を支払うことは置き換えられない）
-- 【出】《緑》：あなたのエナゾーンからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 에나 존의 《オサキ》 1장으로 《緑》 2개나 3개를 낸다(《無》는 안 된다)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_PAY_MULTI)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(LOCATION_ENA,0)
  e0:SetTarget(function(e,x) return x:IsSetCard(SET_OSAKI) end)
  e0:SetValue(COLOR_GREEN|(2<<8)|(3<<12))
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{G}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
