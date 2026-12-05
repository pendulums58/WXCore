-- WXDi-P10-025 遊月・レッドベリル
-- 【起】《ゲーム１回》《無》：あなたのシグニを２体まで対象とし、ターン終了時まで、それらは「【常】：このシグニは正面のシグニのパワーが10000以上であるかぎり、【アサシン】を得る。」を得る。
-- （【アサシン】を持つシグニがアタックすると正面のシグニとバトルをせず対戦相手にダメージを与える）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_ASSIST)
  e1:SetCountLimit(1,true)
  e1:SetEnaCost("{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,0,2,nil)
  end)
  e1:SetOperation(function(e)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then
        -- [まで] ターン終了時まで 얻는 【常】([の間] 정면 파워는 매번 본다)
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetDescription(aux.Ability(id,0))
        e1:SetCode(EFFECT_ASSASSIN)
        e1:SetCondition(function(e2) local f=e2:GetHandler():GetFrontCard() return f~=nil and f:GetPower()>=10000 end)
        e1:SetReset(RESET_PHASE+PHASE_END)
        tc:GrantEffect(e1)
      end
    end
  end)
  c:RegisterEffect(e1)
end
