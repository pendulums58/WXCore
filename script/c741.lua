-- WXDi-P06-042 コードアンシエンツ　イオナ//メモリア
-- 【常】：このシグニの正面のシグニは可能ならばアタックしなければならない。（他のシグニより先にアタックしなければならない）
-- 【自】：このシグニがアタックしたとき、表記されているパワーと異なるパワーの対戦相手のシグニ１体を対象とし、《黒》《黒》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【出】：このシグニがトラッシュから場に出た場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－1000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 EFFECT_MUST_ATTACK label 1: 정면 시그니가 다른 시그니보다 먼저(FAQ 2). 어택 코스트가 있으면 강제가 아니다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MUST_ATTACK)
  e1:SetLabel(1)  -- 「他のシグニより先に」
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsSigni() and x==e:GetHandler():GetFrontCard() end)
  c:RegisterEffect(e1)
  -- 수정·기본 파워 변경으로 표기와 달라진 시그니(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()~=x:GetOriginalPower() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{B}{B}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{B}{B}") and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetHandler():IsPreviousLocation(LOCATION_TRASH) then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-1000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
end
