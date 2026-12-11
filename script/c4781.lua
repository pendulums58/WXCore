-- WXDi-D07-002 エクス・ワン
-- 【常】：このカードが【ソウル】として付いているシグニは「【自】《ターン１回》：このシグニがアタックしたとき、カードを１枚引くか【エナチャージ１】をする。」を得る。
-- （【ソウル】はシグニに１枚まで付き、そのシグニが場を離れるとルリグトラッシュに置かれる）
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Ability(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetCountLimit(1)
  g:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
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
