-- WX25-P1-TK2 背闇之陣
-- （クラフトであるアーツは、使用後にゲームから除外される）
-- 手札を３枚捨てる。そうした場合、対戦相手のすべてのシグニをバニッシュする。
-- 【常】：このアーツはあなたの、コストや効果でルリグデッキから他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<3 then return end
    if aux.Discard(tp,3)==3 then Duel.Banish(Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)) end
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
