-- WXDi-P10-030 ウリス・オーラ
-- 【出】：あなたのルリグ１体を対象とし、ターン終了時まで、それは「【自】《ターン１回》：このルリグがアタックしたとき、あなたのシグニを２体まで場からトラッシュに置く。その後、あなたのトラッシュからこの方法でトラッシュに置いたシグニ１体につき【ライフバースト】を持たないカード１枚を対象とし、それらをライフクロスに加える。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    -- 【ライズ】 아래 카드는 룰 처리로 가니 세지 않는다(FAQ 2). 놓는 순서는 내가 정한다(FAQ 1)
    g:SetOperation(function(e2,tp2)
      local sg=Duel.SelectCards(tp2,Duel.GetMatchingGroup(Card.IsSigni,tp2,LOCATION_SZONE,0,nil),0,2)
      local n=sg:GetCount()>0 and Duel.SendToTrash(sg,REASON_EFFECT) or 0
      if n==0 then return end
      local t=Duel.SelectTarget(tp2,function(x) return not x:IsLifeBurst() end,tp2,LOCATION_TRASH,0,n,n,nil)
      if t:GetCount()>0 then aux.ToLifeTopInOrder(tp2,t) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
