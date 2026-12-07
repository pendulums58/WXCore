-- WX25-P2-TK06 蒼穹将姫　ユミル
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計３枚トラッシュに置く
-- 【自】：あなたのアタックフェイズ開始時、対戦相手の凍結状態のすべてのシグニをダウンし、対戦相手の他のすべてのシグニを凍結する。
-- 【出】：対戦相手のルリグ１体を対象とし、それを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddResonaProc(c,3,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local all=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
    local frozen=all:Filter(function(x) return x:IsFrozen() end,nil)
    for x in frozen:Iter() do Duel.Down(x) end
    for x in all:Iter() do if not frozen:IsContains(x) then Duel.Freeze(x) end end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e2)
end
