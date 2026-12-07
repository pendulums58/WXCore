-- WX25-P3-005 ブルー・ディストラクト
-- カードを４枚引き、手札を２枚まで捨てる。この方法で捨てたカード１枚につき対戦相手は手札を１枚捨てる。
-- 《リコレクトアイコン》［４枚以上］その後、追加でエクシード３を支払ってもよい。そうした場合、対戦相手のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,4)
    local d=Duel.SelectDiscard(tp,0,2)
    local n=d:GetCount()
    if n>0 then Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD) aux.Discard(1-tp,n) end
    if not recollect(tp,4) or not aux.PayExceed(tp,3) then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.SendToDeckBottom(Group.CreateGroup(tc),false) end
  end)
  c:RegisterEffect(e1)
end
