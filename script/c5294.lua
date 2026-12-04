-- WXDi-P06-046 聖将　ラウンド
-- 【常】：あなたのライフクロスが２枚以下であるかぎり、このシグニのパワーは＋4000される。
-- 【常】：あなたのライフクロスが０枚であるかぎり、このシグニは「【常】：対戦相手のターンの間、対戦相手の効果によってバニッシュされない。」を得る。（シグニとのバトルやパワーが０以下になった場合はバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 0장이면 둘 다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_LIFE,0,nil):GetCount()<=2 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  -- [の間] 얻은 【常】(라이프 0장인 동안, 상대 턴 동안, 상대 효과의 바니시만)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_BANISH_IMMUNE)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e)
    local p=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=p and Duel.GetMatchingGroup(nil,p,LOCATION_LIFE,0,nil):GetCount()==0
  end)
  e2:SetValue(function(e,src,sp) return sp~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e2)
end
