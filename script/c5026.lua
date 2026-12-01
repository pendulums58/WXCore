-- WXDi-P02-060 コードアート　Ｓトーブ
-- 【常】：あなたのトラッシュにスペルがあるかぎり、このシグニのパワーは＋3000される。
-- 【出】《赤》《赤》《赤》：あなたのトラッシュにスペルが５枚以上ある場合、ターン終了時まで、このシグニは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local spells=function(p) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) end,p,LOCATION_TRASH,0,nil):GetCount() end
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return spells(e:GetHandlerPlayer())>0 end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 코스트를 낸 뒤에 센다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}{R}{R}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if spells(tp)>=5 and h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
