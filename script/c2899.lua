-- WX17-005 鎧終一触
-- ベット―《コインアイコン》
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それを《サーバント　ＺＥＲＯ》にする。あなたがベットしていた場合、代わりにターン終了時まで、対戦相手のすべてのシグニを《サーバント　ＺＥＲＯ》にする。
-- （《サーバント　ＺＥＲＯ》はレベル１、＜精元＞、パワー1000、無色で能力を持たないシグニである）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetBet(1)
  e1:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで 《サーバント　ＺＥＲＯ》가 된다(레벨·클래스·파워·색·능력 모두 그 카드)
    local g=Duel.IsBet() and Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil) or Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    for tc in g:Iter() do Duel.BecomeCopy(tc,aux.SERVANT_ZERO,RESET_PHASE+PHASE_END) end
  end)
  c:RegisterEffect(e1)
end
