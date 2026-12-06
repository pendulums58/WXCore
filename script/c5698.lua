-- WXDi-P13-004A UNKNOWN
-- チェックゾーンにあるこのカードを裏返して《UNKNOWN-CODE-RU-》を場に出す。この方法で場に出た《UNKNOWN-CODE-RU-》が場を離れる場合、代わりにゲームから除外される。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_CHECK) or not Duel.Flip(h,5699) then return end
    -- 못 내면(루리그 레벨 2 이하·존이 다 찼다) 체크 존에 남아 사용이 끝난 피스로 제외(FAQ 2)
    if not Duel.PutOnField(h,tp) then return end
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetValue(aux.REDIRECT.LEAVE_EXCLUDE)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
end
