-- WX24-P2-052 参ノ遊姫　ボールペンマワシ
-- 【自】《ターン１回》：アタックフェイズの間、あなたの＜遊具＞のシグニ１体が場を離れたとき、あなたの手札からレベル２以下の＜遊具＞のシグニ１枚をダウン状態で場に出してもよい。そのシグニの【出】能力は発動しない。
-- 【自】：このシグニがアタックしたとき、あなたの場に《あきら☆らっきー》がいる場合、対戦相手のシグニ１体を対象とし、あなたの他の＜遊具＞のシグニ１体を場からデッキの一番下に置いてもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 자신이 떠나도(FAQ 1). 빈 시그니 존 어디든(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.GetPhase()==PHASE_ATTACK and x and x:IsSigni() and x:GetPreviousControler()==tp and x:IsClass(0,RACE_YUGU)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:IsLevelBetween(0,2) end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.PutOnField(Duel.SelectCards(tp,g,1,1):GetFirst(),tp,true,true)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3442) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_SIGNI,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(Duel.SelectCards(tp,g,1,1),false)
    aux.AddPower(e,tc,-12000)
  end)
  c:RegisterEffect(e2)
end
