-- WX20-055 不屈の僭帝　エンジュ
-- 【常】：《ライズアイコン》を持つあなたのシグニ１体がバニッシュされる場合、代わりにこのシグニをバニッシュしてもよい。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 《ライズアイコン》を持つシグニがバニッシュされる場合、代わりにこのシグニをバニッシュしてもよい
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_BANISH_REPLACE)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(LOCATION_SZONE,0)
  e0:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() and x:HasRiseIcon() end)
  -- 이 시그니가 「バニッシュされない」면 대신할 수 없다(FAQ 2)
  e0:SetValue(function(e) return not e:GetHandler():HasKeyword(EFFECT_CANNOT_BANISH) end)
  e0:SetOperation(function(e) Duel.Banish(e:GetHandler()) end)
  c:RegisterEffect(e0)
end
