-- WXDi-P03-041 幻水神　ホタルイカ
-- 【ハーモニー】白のルリグ１体（このシグニが場に出たとき、あなたのアップ状態の白のルリグ１体をダウンしないかぎり、これをダウンする）
-- 【自】：あなたのアタックフェイズ開始時、カードを１枚引く。
-- 【自】《ターン１回》：あなたが自分の効果によってカードを１枚以上捨てたとき、対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),1,function(x) return x:IsColor(COLOR_WHITE) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if rp~=tp or r&REASON_EFFECT==0 or r&REASON_DISCARD==0 then return false end
    return eg:Filter(function(x) return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) end,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
end
