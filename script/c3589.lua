-- WX24-P4-007 ブッパ・フラストレーション
-- 以下の３つを行う。
-- ①対戦相手は自分のシグニ１体を場からトラッシュに置かないかぎり、手札を３枚捨てる。
-- ②対戦相手は手札を３枚捨てないかぎり、自分のシグニ１体を選びトラッシュに置く。
-- ③次の対戦相手のメインフェイズとアタックフェイズの間、対戦相手のトラッシュにあるカードは対戦相手の効果によって他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 못 하는 쪽을 골라도 된다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    local function signi() return Duel.GetMatchingGroup(Card.IsSigni,o,LOCATION_SIGNI,0,nil) end
    if Duel.SelectOption(o,aux.Stringid(id,3),aux.Stringid(id,4))==0 then
      Duel.SendToTrash(Duel.SelectCards(o,signi(),1,1),REASON_EFFECT)
    else
      aux.Discard(o,3)
    end
    if Duel.SelectOption(o,aux.Stringid(id,4),aux.Stringid(id,3))==0 then
      aux.Discard(o,3)
    else
      Duel.SendToTrash(Duel.SelectCards(o,signi(),1,1),REASON_EFFECT)
    end
    local turn=Duel.GetTurnCount()
    -- [の間] 次の対戦相手のメインフェイズとアタックフェイズの間. 리프레시(룰)는 막지 않는다(FAQ 3)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_NO_MOVE)
    e2:SetTargetRange(0,LOCATION_TRASH)
    e2:SetCondition(function()
      return Duel.GetTurnCount()~=turn and Duel.GetTurnPlayer()==o and (Duel.GetPhase()==PHASE_MAIN or Duel.GetPhase()==PHASE_ATTACK)
    end)
    e2:SetValue(function(e3,x,to,r,rp) return r&REASON_EFFECT~=0 and rp==o end)
    e2:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
