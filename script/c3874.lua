-- WX25-P1-002 シャボン・リフレクション
-- ブースト―《白》《無》《無》（このアーツを使用する際、使用コストとして追加で《白》《無》《無》を支払ってもよい）
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。あなたがブーストしていた場合、それを手札に戻す。
local s,id=GetID()
local BOOST="{W}{C}{C}"
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- ブースト: 사용 선언 때 추가 코스트를 낼지 묻는다(label 1 = ブーストした)
  e1:SetDeclare(function(e,tp)
    e:SetLabel(0)
    local base=Duel.GetUseCost()
    if Duel.CanPayEna(tp,base..BOOST) and Duel.SelectYesNo(tp) then
      e:SetLabel(1)
      Duel.SetUseCost(base..BOOST)
    end
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  -- 능력을 잃게 한 뒤 패로(「場から移動しない」도 잃는다, FAQ 1)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(e1)
    if e:GetLabel()==1 then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
