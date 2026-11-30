-- WX16-021 驚天動地
-- このターン、あなたの＜英知＞のシグニがシグニのない対戦相手のシグニゾーンにアタックする場合、代わりにそのアタックではそのシグニゾーンの正面にあるかのように対戦相手にダメージを与える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- [の間] 「このターン」 ＜英知＞ 시그니가 빈 상대 시그니 존에 어택하면 정면에 있는 것처럼 데미지(옆 존과 함께여도 한 번, FAQ 3·5)
  e1:SetOperation(function(e,tp)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_EMPTY_ZONE_DAMAGE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
