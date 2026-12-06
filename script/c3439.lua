-- WX24-P2-018 熾炎舞　遊月・参
-- 【自】：あなたのアタックフェイズ開始時、あなたの＜龍獣＞のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手が《無》《無》《無》を支払わないかぎり、ターン終了時まで、このシグニは【アサシン】を得る。」を得る。
-- 【起】《ゲーム１回》真直ぐな心《赤×0》：以下の２つから１つを選ぶ。①対戦相手は自分のエナゾーンからカードを３枚選びトラッシュに置く。②あなたのシグニ１体を対象とし、ターン終了時まで、それは【ダブルクラッシュ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}")) then return end
    -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、対戦相手が《無》×3を支払わないかぎり、…【アサシン】を得る。」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local h=e2:GetHandler()
      if Duel.CanPayEna(1-tp2,"{C}{C}{C}") and Duel.SelectYesNo(1-tp2) and Duel.PayEna(1-tp2,"{C}{C}{C}") then return end
      if h:IsLocation(LOCATION_SIGNI) then aux.GrantKeyword(e2,h,EFFECT_ASSASSIN) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil) end
  end)
  -- 2장 이하면 전부(FAQ 1)
  e2:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
      if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,math.min(3,g:GetCount()),3),REASON_EFFECT) end
      return
    end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_DOUBLE_CRUSH) end
  end)
  c:RegisterEffect(e2)
end
