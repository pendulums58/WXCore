-- WX24-P2-056 コードオーダー　メロンパフェ
-- 【常】：このシグニのパワーはこのシグニの下にあるカード１枚につき＋1000される。
-- 【自】：あなたのアタックフェイズ開始時、このシグニの下にあるカード３枚をトラッシュに置いてもよい。そうした場合、【エナチャージ２】をする。
-- 【出】：あなたのトラッシュからあなたのルリグトラッシュにあるアーツ１枚につきカードを１枚まで対象とし、それらをこのシグニの下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetValue(function(e) return 1000*e:GetHandler():GetUnderGroup():GetCount() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():GetUnderGroup():GetCount()>=3 end)
  e2:SetOperation(function(e,tp)
    local u=e:GetHandler():GetUnderGroup()
    if u:GetCount()<3 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,u,3,3),REASON_EFFECT)
    Duel.EnaCharge(tp,2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()
    if n>0 then Duel.SelectTarget(tp,nil,tp,LOCATION_TRASH,0,0,n,nil) end
  end)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 and h:IsLocation(LOCATION_SIGNI) then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e3)
end
