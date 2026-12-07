-- WX25-P1-TK1 ダーク・バウンダリー
-- （クラフトであるアーツは、使用後にゲームから除外される）
-- 対戦相手のシグニを２体まで対象とし、それらを手札に戻す。
-- 【常】：このアーツはあなたの、コストや効果でルリグデッキから他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.SendToHand(x) end end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 자기 코스트·효과로 루리그 덱에서 옮겨지지 않는다(FAQ 2)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE)
  g:SetDescription(aux.Ability(id,1))
  g:SetCode(EFFECT_NO_MOVE)
  g:SetRange(LOCATION_LDECK)
  g:SetValue(function(e,x,to,r,rp) return r&(REASON_COST|REASON_EFFECT)~=0 and rp==e:GetHandlerPlayer() end)
  c:RegisterEffect(g)
end
