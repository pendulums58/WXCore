-- WX20-044-CB 変英の額面　＃ウェブマネー＃
-- 【常】：あなたの【英知】能力の条件がこのシグニのレベルを参照する場合、このシグニのレベルは１であり２であり３であるとして扱う。
-- （実際のレベルは変わらない。例えばこのシグニの他にレベル２と３の＜英知＞のシグニがある場合、【英知＝６】と【英知＝７】と【英知＝８】はすべてその条件を満たす）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 aux.EichiCon이 aux.eichi_level로 본다(분류용 표시)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e0)
end
