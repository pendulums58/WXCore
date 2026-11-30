-- WXDi-P01-039 羅星姫　サタン
-- 【常】：あなたのデッキとトラッシュにあるレベル３とレベル２のシグニの基本レベルは１になる。
-- 【常】：あなたのターンの間、対戦相手の効果によってあなたのレベル１のシグニはバニッシュされない。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 장의 시그니 레벨은 바뀌지 않는다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SET_BASE_LEVEL)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_MDECK+LOCATION_TRASH,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and (x:GetOriginalLevel()==2 or x:GetOriginalLevel()==3) end)
  e1:SetValue(1)
  c:RegisterEffect(e1)
  -- [の間] 【常】 효과 바니시만. 배틀·룰 처리 바니시는 막지 않는다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_BANISH_IMMUNE)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x:IsSigni() and x:GetLevel()==1 end)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e2:SetValue(function(e,sc,sp) return sp~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.Down(x) end
    end
  end)
  c:RegisterEffect(e3)
end
