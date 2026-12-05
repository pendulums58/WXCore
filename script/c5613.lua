-- WXDi-P11-061 羅原　C2H6
-- 【ライズ】あなたの＜原子＞のシグニ１体の上に置く（この条件を満たさなければ場に出せない）
-- 【出】：対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,aux.ClassFilter(0,RACE_GENSHI))
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(aux.BanishPowerTarget(2000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
