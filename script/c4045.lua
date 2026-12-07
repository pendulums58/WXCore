-- WX25-P2-082 コードアート　Fットマッサージャー
-- 【自】：あなたのアタックフェイズ開始時、手札から＜電機＞のシグニを１枚捨ててもよい。そうした場合、対戦相手は手札を１枚捨てる。この効果であなたが黒の＜電機＞のシグニを捨てた場合、代わりに対戦相手の手札を１枚見ないで選び、捨てさせる。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
local denki=aux.ClassFilter(0,RACE_DENKI)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(denki,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local x=Duel.SelectDiscard(tp,1,1,denki):GetFirst()
    if not x then return end
    local black=x:IsColor(COLOR_BLACK)
    Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)
    if not black then aux.Discard(1-tp,1) return end
    local hand=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if hand:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,hand,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [の間] 「このターン」 그 카드(같은 객체)가 어택할 때마다
    local fid=tc:GetFieldID()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.LifeBurst(id))
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg) local a=eg:GetFirst() return a and a:GetFieldID()==fid end)
    e1:SetOperation(function(e2,tp2)
      local opp=1-tp2
      if Duel.GetMatchingGroup(nil,opp,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(opp) then
        Duel.SendToTrash(Duel.SelectDiscard(opp,3,3),REASON_EFFECT+REASON_DISCARD)
        return
      end
      Duel.NegateAttack()
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
