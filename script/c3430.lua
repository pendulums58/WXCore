-- WX24-P2-007 虚心坦懐
-- あなたのエナゾーンからあなたのセンタールリグと共通する色を持つシグニを３枚まで対象とし、それらを場に出す。ターン終了時まで、あなたのすべてのシグニは「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、それのレベル１につき《無》を支払ってもよい。そうした場合、それをエナゾーンに置く。」を得る。
-- 《リコレクトアイコン》［４枚以上］追加でターン終了時まで、あなたのすべてのシグニは「【自】：アタックフェイズ開始時、【エナチャージ１】をする。」を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=aux.CenterColor(tp)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp,LOCATION_ENA,0,0,3,nil)
  end)
  -- [まで] 처리할 때 장에 있는 시그니만(FAQ 1). 에나에 두기는 바니시가 아니다(FAQ 2)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end end
    local rc=recollect(tp,4)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
      end)
      g:SetOperation(function(e2,tp2)
        local o=Duel.GetFirstTarget()
        if not (o and o:IsRelateToEffect(e2)) then return end
        local cost=string.rep("{C}",o:GetLevel())
        if Duel.CanPayEna(tp2,cost) and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,cost) then Duel.SendToEna(o) end
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(g)
      if rc then
        local g2=Effect.CreateEffect(e:GetHandler())
        g2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
        g2:SetDescription(aux.Stringid(id,1))
        g2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
        g2:SetRange(LOCATION_SIGNI)
        g2:SetOperation(aux.EnaChargeOp(1))
        g2:SetReset(RESET_PHASE+PHASE_END)
        x:GrantEffect(g2)
      end
    end
  end)
  c:RegisterEffect(e1)
end
