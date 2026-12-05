-- WXDi-P11-080 中装　デウス//メモリア
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、このシグニの下からカードを好きな枚数トラッシュに置く。ターン終了時まで、それのパワーをこの方法でトラッシュに置いたカード１枚につき－3000する。
-- 【出】：あなたは手札を２枚までこのシグニの下に置く。
-- （シグニの下に置かれるカードは表向きである）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local u=e:GetHandler():GetUnderGroup()
    if u:GetCount()==0 then return end
    local n=Duel.SendToTrash(Duel.SelectCards(tp,u,0,u:GetCount()),REASON_EFFECT)
    if n>0 and tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-3000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 or not h:IsLocation(LOCATION_SZONE) then return end
    local pick=Duel.SelectCards(tp,g,0,2)
    if pick:GetCount()>0 then Duel.PutUnder(h,pick) end
  end)
  c:RegisterEffect(e2)
end
