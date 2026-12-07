-- WX25-P2-TK04 コードヒート　ウィクロンジャーロボ
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計３枚トラッシュに置く
-- 【常】：このシグニが対戦相手の効果によって場を離れる場合、代わりにこの能力を失う。そうした場合、このシグニをダウンする。
-- 【自】：このシグニがアタックしたとき、対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
-- 다운 상태여도 막고 다운한 채로(FAQ 1). 파워 0 룰 바니시는 상대 효과가 아니다(FAQ 2)
aux.LEAVE_GUARD_OPS[id]=function(ge,x)
  ge:SetLabel(2)  -- 이 능력을 잃는다(장에 있는 동안)
  Duel.Down(ge:GetHandler())
end
function s.initial_effect(c)
  aux.AddResonaProc(c,3,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return e:GetLabel()~=2 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(aux.BanishPowerTarget(12000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
