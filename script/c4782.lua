-- WXDi-D07-003 エクス・ツー
-- 【常】：このカードが【ソウル】として付いているシグニは「【自】《ターン１回》：このシグニがアタックしたとき、対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。」を得る。
-- （【ソウル】はシグニに１枚まで付き、そのシグニが場を離れるとルリグトラッシュに置かれる）
local s,id=GetID()
function s.initial_effect(c)
  -- 정면을 바니시하면 어택은 정면이 빈 것으로 처리된다(FAQ 2)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Ability(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetCountLimit(1)
  g:SetTarget(aux.BanishPowerTarget(12000))
  g:SetOperation(aux.BanishOp)
  s.SoulGrant(c,aux.Ability(id,0),g)
end
-- [の間] 【常】 【ソウル】로 붙은 시그니가 얻는다
function s.SoulGrant(c,desc,g)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(desc)
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SOUL)
  e1:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetHost() end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
end
