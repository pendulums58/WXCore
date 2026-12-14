-- PR-Di094 救済の信徒 ハイティ（ハイティ＆ふたせ DEBUT PARTY 参加賞）
-- 【自】：あなたのメインフェイズ開始時、以下の２つから１つを選ぶ。①対戦相手のシグニ１体を対象とし、あなたの白のシグニ１体を場からトラッシュに置いてもよい。そうした場合、それをトラッシュに置く。②対戦相手のシグニを２体まで対象とし、あなたのライフクロス１枚をトラッシュに置いてもよい。そうした場合、それらをトラッシュに置く。
-- 【起】《ゲーム１回》エンブレイス ルリグデッキからアーツ１枚をルリグトラッシュに置く：対戦相手のライフクロス１枚をトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      local own=Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_SIGNI,0,nil)
      if not (tc and own:GetCount()>0 and Duel.SelectYesNo(tp)) then return end
      if Duel.SendToTrash(Duel.SelectCards(tp,own,1,1),REASON_EFFECT)>0 and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
    else
      local g=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
      local life=Duel.GetLifetopGroup(tp,1)
      if not (g:GetCount()>0 and life:GetCount()>0 and Duel.SelectYesNo(tp)) then return end
      if Duel.SendToTrash(life,REASON_EFFECT)>0 then
        g=g:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
        if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LDECK,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToLrigTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetLifetopGroup(1-tp,1)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
