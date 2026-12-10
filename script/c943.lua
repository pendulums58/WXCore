-- SPDi43-20 コードラビリンス　Mミラーボ
-- 【自】：このシグニがアタックしたとき、あなたの場に《VOGUE3-EXTREME ムジカ》がいる場合、あなたの他のレベル２以上のシグニ１体を対象とし、《黒》《無》を支払ってもよい。そうした場合、それとこのシグニの場所を入れ替える。
-- 【出】：対戦相手の場にあるすべてのシグニを好きなように配置し直す。
local s,id=GetID()
local MUZICA=937
function s.initial_effect(c)
  -- 바꾼 뒤의 정면으로 어택을 처리한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(MUZICA) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=2 end,tp,LOCATION_SIGNI,0,1,1,e:GetHandler())
  end)
  e1:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SIGNI)) then return end
    if Duel.CanPayEna(tp,"{B}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}{C}") then Duel.SwapSigni(h,tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.Rearrange(tp,1-tp) end)
  c:RegisterEffect(e2)
end
