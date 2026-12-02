-- WXK11-023 聖墓の蒼天　ムンカルン
-- 【自】：このシグニが対戦相手の効果によって場を離れたとき、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【自】：このシグニがアタックしたとき、対戦相手の手札を見て１枚選び、捨てさせる。
-- ライフバースト：あなたのトラッシュから同じレベルのシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 룰 처리의 바니시·배치 바꾸기·【トラップ】로 만들기는 아니다(FAQ 1·2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return r&REASON_EFFECT~=0 and rp~=tp end)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    Duel.ConfirmCards(tp,h)
    Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD)
  end)
  c:RegisterEffect(e2)
  -- 2장을 대상으로 할 수 없으면 1장도 넣지 않는다(FAQ 4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    -- 같은 레벨 짝이 있는 시그니만 후보. 짝이 없으면 고르지 않는다
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_TRASH,0,nil)
    local function paired(x) return g:Filter(function(y) return y~=x and y:GetLevel()==x:GetLevel() end,nil):GetCount()>0 end
    if g:Filter(paired,nil):GetCount()==0 then return end
    Duel.SetSelectCheck(function(sg) local lv for x in sg:Iter() do if lv and x:GetLevel()~=lv then return false end lv=x:GetLevel() end return true end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and paired(x) end,tp,LOCATION_TRASH,0,2,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==2 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e3)
end
