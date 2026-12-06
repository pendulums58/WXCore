-- WX24-P3-053 参ノ遊姫　フンスイショー
-- 【自】：アタックフェイズの間、このシグニが場を離れたとき、カードを１枚引き、手札からレベル２以下のシグニ１枚をダウン状態で場に出してもよい。そのシグニの【出】能力は発動しない。
-- 【自】：このシグニがアタックしたとき、このシグニを場からデッキの一番下に置いてもよい。そうした場合、対戦相手は手札を２枚捨てる。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 뽑기는 강제, 내기는 임의(FAQ 2). 아래 능력으로 덱에 가도 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetCondition(function() return Duel.GetPhase()==PHASE_ATTACK end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsLevelBetween(0,2) end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.PutOnField(Duel.SelectCards(tp,g,1,1):GetFirst(),tp,true,true)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(h,false)
    aux.Discard(1-tp,2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e3)
end
