-- WXDi-P16-053 凶将姫　ソウソウ
-- 【自】：このシグニがアタックしたとき、対戦相手のデッキの上からカードを４枚トラッシュに置く。その後、対戦相手のトラッシュにあるいずれかのカードと同じ名前の対戦相手のシグニ１体を対象とし、《黒》《黒》《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 4장을 트래시에 둔 뒤 대상을 고른다. 덱이 0장이 되어도 끝까지(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,4)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    local trash=Duel.GetMatchingGroup(nil,tp,0,LOCATION_TRASH,nil)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and trash:Filter(function(y) return y:IsSameName(x) end,nil):GetCount()>0 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc and Duel.CanPayEna(tp,"{B}{B}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}{B}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
