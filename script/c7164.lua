-- PR-Di098 別離の離別　ふたせ＝サード（ハイティ＆ふたせ DEBUT PARTY 参加賞）
-- 【自】：あなたのターン終了時、あなたの青のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは【シャドウ】を得る。
-- 【起】《ゲーム１回》《青×0》アクチュアリティ：カードを５枚引く。次のあなたのアタックフェイズ開始時、手札を好きな枚数捨てる。その後、この方法で捨てたカード３枚につきあなたのシグニ１体を対象とし、ターン終了時まで、それらは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if not tc then return end
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetCode(EFFECT_SHADOW)
    g:SetReset(RESET_PHASE+PHASE_END,2)  -- [まで] 次の対戦相手のターン終了時まで
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,5)
    -- 이 턴의 어택 페이즈 개시 시 한 번(WX24-P1-012와 같은 처리)
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 and not done end)
    e1:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      local h=Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil)
      local n=h:GetCount()>0 and Duel.SendToTrash(Duel.SelectDiscard(tp2,0,h:GetCount()),REASON_EFFECT+REASON_DISCARD) or 0
      local k=math.min(n//3,Duel.GetMatchingGroup(Card.IsSigni,tp2,LOCATION_SIGNI,0,nil):GetCount())
      if k==0 then return end
      for x in Duel.SelectTarget(tp2,Card.IsSigni,tp2,LOCATION_SIGNI,0,k,k,nil):Iter() do
        aux.GrantKeyword(e,x,EFFECT_ASSASSIN)  -- [まで] ターン終了時まで
      end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
