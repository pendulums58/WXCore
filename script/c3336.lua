-- WXDi-P04-083 ツヴァイ＝ヒアリ
-- 【常】《自分ターン》：このシグニの正面のシグニのパワーをそのシグニのレベル１につき－1000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 나온 시그니가 0 이하가 되어 바니시돼도 【出】은 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x==e:GetHandler():GetFrontCard() end)
  e1:SetValue(function(e,x) return -1000*x:GetLevel() end)
  c:RegisterEffect(e1)
end
