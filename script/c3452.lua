-- WX24-P2-036 プリーズ・ストップ
-- 手札からシグニを好きな枚数捨てる。その後、この方法で捨てたシグニ１枚につきそのシグニと同じレベルの対戦相手のシグニ１体を対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 레벨 1 한 장·레벨 3 두 장이면 레벨 1 한 체와 레벨 3 두 체(FAQ 1)
  e1:SetOperation(function(e,tp)
    local d=Duel.SelectDiscard(tp,0,99,Card.IsSigni)
    if d:GetCount()==0 then return end
    local need={}
    for x in d:Iter() do local lv=x:GetLevel() need[lv]=(need[lv] or 0)+1 end
    Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD)
    local all=Group.CreateGroup()
    for lv,n in pairs(need) do
      all:Merge(Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SIGNI,0,n,nil))
    end
    for x in all:Iter() do Duel.Down(x) end
  end)
  c:RegisterEffect(e1)
end
