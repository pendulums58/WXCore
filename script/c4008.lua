-- WX25-P2-042 高速滑走
-- 対戦相手のシグニ１体を対象とし、このターン、次にそれがアタックしたとき、そのアタックを無効にする。あなたのエナゾーンからカードを３枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local hand=Group.CreateGroup()
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:IsLocation(LOCATION_SIGNI) then
          -- [の間] 「このターン、次に」: 그 시그니(같은 객체)의 다음 어택 한 번
          local fid,done=x:GetFieldID(),false
          local e1=Effect.CreateEffect(e:GetHandler())
          e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
          e1:SetDescription(aux.Ability(id,0))
          e1:SetCode(EVENT_ATTACK)
          e1:SetCondition(function(e2,tp2,eg) local a=eg:GetFirst() return not done and a and a:GetFieldID()==fid end)
          e1:SetOperation(function() done=true Duel.NegateAttack() end)
          e1:SetReset(RESET_PHASE+PHASE_END)
          Duel.RegisterEffect(e1,tp)
        else
          hand:AddCard(x)
        end
      end
    end
    if hand:GetCount()>0 then Duel.SendToHand(hand,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
