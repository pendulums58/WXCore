-- WXDi-P05-041 轟砲　ティーガー
-- 【常】：このシグニが覚醒状態であるかぎり、このシグニのパワーは＋1000され、このシグニは【ランサー】と【シャドウ（パワー10000以下のシグニ）】を得る。
-- 【自】：このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、このシグニは覚醒する。（シグニは覚醒すると場にあるかぎり覚醒状態になる）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 【シャドウ】는 라이프 버스트의 시그니도, 그 시그니의 장 밖 파워로 본다(FAQ 2·3)
  for _,code in ipairs{EFFECT_UPDATE_POWER,EFFECT_LANCER,EFFECT_SHADOW} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e) return e:GetHandler():IsAwakened() end)
    if code==EFFECT_UPDATE_POWER then e1:SetValue(1000) end
    if code==EFFECT_SHADOW then e1:SetValue(function(e,x) return x and x:IsSigni() and x:GetPower()<=10000 end) end
    c:RegisterEffect(e1)
  end
  c:RegisterEffect(s.AwakenOnBattleBanish(c,aux.Ability(id,1)))
end
-- 「このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、このシグニは覚醒する」
function s.AwakenOnBattleBanish(c,desc)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(desc)
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:GetOwner()~=tp
  end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Awaken(h) end
  end)
  return e1
end
