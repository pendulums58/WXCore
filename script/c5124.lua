-- WXDi-P04-009 ノンストップ　Dr.タマゴ
-- 【自】：このルリグがアタックしたとき、このルリグの下からカード１枚をルリグトラッシュに置いてもよい。そうした場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【自】：あなたの効果によって対戦相手が手札を１枚捨てたとき、対戦相手のシグニ１体を対象とし、それを凍結する。
-- 【起】《ゲーム１回》《青×0》：各プレイヤーはカードを２枚引く。あなたは対戦相手の手札を２枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local u=e:GetHandler():GetUnderGroup()
    if u:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToLrigTrash(Duel.SelectCards(tp,u,1,1),REASON_EFFECT)>0 then s.blind(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 실제로 버렸을 때만, 1장마다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCondition(s.discon)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    Duel.Draw(1-tp,2)
    s.blind(tp,2)
  end)
  c:RegisterEffect(e3)
end
-- 「あなたの効果によって対戦相手が手札を１枚捨てたとき」
function s.discon(e,tp,eg,ep,ev,re,r,rp)
  local x=eg:GetFirst()
  return rp==tp and r&REASON_DISCARD~=0 and r&REASON_EFFECT~=0 and x:GetOwner()~=tp and x:IsPreviousLocation(LOCATION_HAND)
end
-- 「対戦相手の手札をＮ枚見ないで選び、捨てさせる」
function s.blind(tp,n)
  local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
  if h:GetCount()==0 then return 0 end
  return Duel.SendToTrash(Duel.SelectCards(tp,h,math.min(n,h:GetCount()),math.min(n,h:GetCount())),REASON_EFFECT+REASON_DISCARD)
end
