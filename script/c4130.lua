-- WX25-P3-061 凶魔姫　アモノウル
-- 【自】：あなたの＜悪魔＞のシグニ１体が場を離れたとき、あなたの場に《虚幸の閻魔姫　ウリス》がいて、このターンにこの能力でシグニを場に出していない場合、あなたのトラッシュからレベル１の＜悪魔＞のシグニ１枚を対象とし、《黒》を支払ってもよい。そうした場合、それをダウン状態で場に出す。それの【出】能力は発動しない。
-- 【起】《ターン１回》《黒》《無》他の＜悪魔＞のシグニ２体を場からトラッシュに置く：対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
local akuma=aux.ClassFilter(0,RACE_AKUMA)
function s.initial_effect(c)
  local put_turn=-1
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg)
    return put_turn~=Duel.GetTurnCount() and eg:Filter(function(x) return x:GetPreviousControler()==tp and x:IsType(TYPE_SIGNI) and x:IsClass(0,RACE_AKUMA) end,nil):GetCount()>0
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(4100) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return akuma(x) and x:GetLevel()==1 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if put_turn==Duel.GetTurnCount() or not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") and Duel.PutOnField(tc,tp,true,true) then put_turn=Duel.GetTurnCount() end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}{C}")
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(akuma,tp,LOCATION_SIGNI,0,e:GetHandler())
    if chk==0 then return g:GetCount()>=2 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_COST)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
