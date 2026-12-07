-- WX25-P1-056 羅原闘姫　Ne
-- 【常】：あなたの＜原子＞のシグニが対戦相手の効果によって場を離れる場合、その移動がバニッシュによるものでないなら、代わりにそのシグニをバニッシュしてもよい。
-- 【起】《ターン１回》《青》アップ状態の＜原子＞のシグニ２体をダウンする：あなたの場に《ミルルン・ケミストリー》がいる場合、ターン終了時まで、このシグニは「【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、それをバニッシュする。」を得る。
local s,id=GetID()
-- 대신 바니시한다(상대 효과에 의한 바니시. FAQ 1). 【シュート】로 트래시에 가는 것은 배틀이라 아니다(FAQ 2)
aux.LEAVE_GUARD_OPS[id]=function(ge,x) Duel.Banish(x) end
function s.initial_effect(c)
  -- [の間] 【常】 label 1 = 바니시가 아닌 이동만
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_GENSHI) end)
  e1:SetLabel(1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{U}")
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() and x:IsClass(0,RACE_GENSHI) end,tp,LOCATION_SIGNI,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    for x in Duel.SelectCards(tp,g,2,2):Iter() do Duel.Down(x,REASON_COST) end
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or Duel.GetMatchingGroup(function(x) return x:IsCardName(3885) end,tp,LOCATION_LRIG,0,nil):GetCount()==0 then return end
    -- [まで] ターン終了時まで 얻은 【自】
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    g:SetRange(LOCATION_SIGNI)
    g:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(aux.BanishOp)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
