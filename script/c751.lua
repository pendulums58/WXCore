-- WXDi-P03-043 コードラビリンス　ギロッポン
-- 【常】：対戦相手がシグニを配置する場合、可能ならばこのシグニの正面に配置しなければならない。
-- 【常】：あなたのターンの間、このシグニは対戦相手の効果によって場からエナゾーン以外の領域に移動しない。
-- 【自】：対戦相手のシグニ１体がこのシグニの正面に配置されたとき、ターン終了時まで、それのパワーを－3000してもよい。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 앞이 막혀 있으면 다른 존에(FAQ 1·2). 배치에 코스트가 들면 그것까지 강제하지 않는다(FAQ 4: 근사, 코어의 정면 강제를 따른다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MUST_FRONT)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
  -- [の間] 【常】 에나에 두기·바니시는 막지 못한다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_NO_MOVE)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e2:SetValue(function(ef,x,to,r,rp) return r&REASON_EFFECT~=0 and x:IsLocation(LOCATION_SZONE) and to~=LOCATION_ENA and rp~=x:GetControler() end)
  c:RegisterEffect(e2)
  for _,code in ipairs({EVENT_ON_PLAY,EVENT_SIGNI_MOVED}) do
    local e3=Effect.CreateEffect(c)
    e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e3:SetDescription(aux.Ability(id,2))
    e3:SetCode(code)
    e3:SetRange(LOCATION_SZONE)
    e3:SetCondition(function(e,tp,eg)
      local x=eg:GetFirst()
      return x:GetControler()~=tp and x:IsSigni() and e:GetHandler():GetFrontCard()==x
    end)
    e3:SetOperation(function(e,tp,eg)
      local x=eg:GetFirst()
      if x:IsLocation(LOCATION_SZONE) and Duel.SelectYesNo(tp) then aux.AddPower(e,x,-3000) end  -- [まで] ターン終了時まで
    end)
    c:RegisterEffect(e3)
  end
end
