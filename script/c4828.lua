-- WXDi-P09-037 聖魔姫　オロチマル
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー12000以下のシグニ１体を対象とし、以下の２つから１つを選ぶ。
-- ①手札を３枚捨ててもよい。そうした場合、それを手札に戻す。
-- ②手札からカード２枚と《ガードアイコン》を持つシグニ１枚を捨ててもよい。そうした場合、それをゲームから除外する。
-- 【出】《白》《無》：あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 돌려보내거나 제외하는 것은 대상인 상대 시그니(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()<3 then return end
    if m==1 then
      if h:Filter(function(x) return x:IsSigni() and x:HasGuardIcon() end,nil):GetCount()==0 then return end
      if not Duel.SelectYesNo(tp) then return end
      Duel.SetSelectCheck(function(g) return g:GetCount()<3 or g:Filter(function(x) return x:IsSigni() and x:HasGuardIcon() end,nil):GetCount()>0 end)
    elseif not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,3,3),REASON_EFFECT+REASON_DISCARD)<3 then return end
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if m==0 then Duel.SendToHand(tc) else Duel.Exclude(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
