-- WXK11-077 エニグマ・オーダー
-- あなたの黒のセンタールリグ１体を対象とし、ターン終了時まで、それは「【自】《ターン１回》：このルリグがアタックしたとき、あなたのシグニ３体を対象とし、それらを場からトラッシュに置いてもよい。その後、この方法でシグニ３体をトラッシュに置いた場合、あなたのトラッシュから対戦相手の選んだカード１枚をライフクロスに加える。」を得る。
-- ライフバースト：あなたのトラッシュから黒のシグニ１枚を対象とし、それを場に出す。そのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- 방금 트래시에 놓은 시그니도 상대가 고를 수 있다(FAQ 1)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,LOCATION_SZONE,0,3,3,nil)
    end)
    g:SetOperation(function(e2,tp2)
      local sg=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e2) end,nil)
      if sg:GetCount()<3 or not Duel.SelectYesNo(tp2) then return end
      if Duel.SendToTrash(sg,REASON_EFFECT)<3 then return end
      local tr=Duel.GetMatchingGroup(nil,tp2,LOCATION_TRASH,0,nil)
      if tr:GetCount()>0 then Duel.SendToLife(Duel.SelectCards(1-tp2,tr,1,1)) end
    end)
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_GRANT)
    e1:SetLabelObject(g)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp,true) end
  end)
  c:RegisterEffect(e2)
end
