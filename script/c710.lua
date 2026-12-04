-- WXDi-P05-081 凶将　カエサル
-- 【出】《黒》：あなたのトラッシュにカードが７枚以上ある場合、ターン終了時まで、このシグニは「【常】：このシグニは正面のシグニのパワーが5000以下であるかぎり、【アサシン】を得る。」を得る。
-- （【アサシン】を持つシグニがアタックすると正面のシグニとバトルをせず対戦相手にダメージを与える）
local s,id=GetID()
function s.initial_effect(c)
  -- 코스트를 낸 뒤 발동할 때 센다(FAQ 1·2). 얻은 【常】는 계속 정면을 본다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) or Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()<7 then return end
    -- [まで] ターン終了時まで / [の間] 얻은 【常】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetCondition(function(e2)
      local f=e2:GetHandler():GetFrontCard()
      return f~=nil and f:GetPower()<=5000
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
