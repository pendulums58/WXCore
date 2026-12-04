-- WXDi-P04-014 マキナ・ワン
-- 【常】：このカードが【ソウル】として付いているシグニは「【自】《ターン１回》：このシグニがアタックしたとき、あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。」を得る。
-- （【ソウル】はシグニに１枚まで付き、そのシグニが場を離れるとルリグトラッシュに置かれる）
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetCountLimit(1)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  s.SoulGrant(c,aux.Ability(id,0),g)
end
-- 「このカードが【ソウル】として付いているシグニは…を得る」([の間] 【常】): 붙어 있는 시그니가 원형 g를 얻는다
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
