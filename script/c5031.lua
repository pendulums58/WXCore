-- WXDi-P02-068 蒼将　ヒジカタ
-- 【常】：このターンにあなたが手札を１枚以上捨てていた場合、このシグニのパワーは＋3000される。
-- 【常】：このターンにあなたが手札を２枚以上捨てていた場合、このシグニは「【自】：このシグニがバトルによって対戦相手のシグニをバニッシュしたとき、対戦相手の手札を１枚見ないで選び、捨てさせる。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대 턴에도. 장수가 많아도 +3000·능력 하나까지(FAQ 1·2)
  local disc=function(e,n) return Duel.GetDiscardedCount(e:GetHandlerPlayer())>=n end
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return disc(e,1) end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_BANISHED)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and eg:GetFirst():GetOwner()~=tp
  end)
  g:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  -- [の間] 【常】 2장 이상 버렸으면 얻는 【自】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_SZONE)
  e2:SetLabelObject(g)
  e2:SetCondition(function(e) return disc(e,2) end)
  c:RegisterEffect(e2)
end
