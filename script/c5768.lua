-- WXDi-P13-079 爆砲　WOLF//ディソナ
-- 【出】エナゾーンから《ディソナアイコン》のカード２枚をトラッシュに置く：ターン終了時まで、このシグニは「【常】：このシグニは正面のシグニがレベル２以下であるかぎり、【ランサー】を得る。」を得る。
-- （【ランサー】を持つシグニがバトルでシグニをバニッシュしたとき、対戦相手のライフクロスを１枚クラッシュする）
local s,id=GetID()
function s.enacost(n)
  return function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>=n end
    Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_COST)
  end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(s.enacost(2))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [の間] ターン終了時まで 이 시그니가 얻는 【常】: 정면 시그니가 레벨 2 이하인 동안 【ランサー】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_LANCER)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e2)
      local f=e2:GetHandler():GetFrontCard()
      return f~=nil and f:GetLevel()<=2
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
