-- WXDi-P16-058 紡ぐ者//メモリア
-- 【常】：このシグニはあなたの場にいるルリグが持つ色を得る。
-- 【常】：対戦相手のターンの間、【シャドウ（このシグニが持つ色）】を得る。（このシグニは対戦相手の、該当する色の能力と効果によって対象にされない）
-- 【自】：あなたのアタックフェイズ開始時、このシグニと共通する色を持たない対戦相手のシグニ１体を対象とし、《無》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.lcolor(tp)
  local col=0
  for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do col=col|l:GetColor() end
  return col
end
function s.initial_effect(c)
  -- [の間] 【常】 장에 있을 때만(FAQ 1). 루리그 3체의 색을 모두(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ADD_COLOR)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e) return s.lcolor(e:GetHandlerPlayer()) end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 무색이면 걸리는 색이 없다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e2:SetValue(function(e,x) return x~=nil and x:GetColor()&e:GetHandler():GetColor()~=0 end)
  c:RegisterEffect(e2)
  -- 무색 시그니는 공통 색이 없어 고를 수 있다(FAQ 4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=e:GetHandler():GetColor()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col==0 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.CanPayEna(tp,"{C}{C}")) or not Duel.SelectYesNo(tp) then return end
    if (Duel.PayEna(tp,"{C}{C}")) and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
