-- WXDi-P16-056 コードハート　ピルルク//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。あなたの場にある＜解放派＞のシグニの下にカードが合計４枚以上ある場合、代わりにターン終了時まで、それのパワーを－8000する。
-- 【出】：あなたのトラッシュから＜解放派＞のシグニ１枚を対象とし、それをこのシグニの下に置く。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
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
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0) or not Duel.SelectYesNo(tp) or aux.Discard(tp,1)==0 then return end
    local n=0
    for x in Duel.GetMatchingGroup(s.kai,tp,LOCATION_SIGNI,0,nil):Iter() do n=n+x:GetUnderGroup():GetCount() end
    if tc:IsRelateToEffect(e) then aux.AddPower(e,tc,n>=4 and -8000 or -5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.kai,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,tc) end
  end)
  c:RegisterEffect(e2)
end
