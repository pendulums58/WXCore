-- WXDi-P04-003 サマーライブブルーズ (ピース)
-- 【使用条件】あなたの場に青のルリグが２体以上いる
-- カードを２枚引く。その後、対戦相手のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLUE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end)
  -- 상대 시그니가 없어도 쓸 수 있다(FAQ 1). 리프레시는 효과가 끝난 뒤(FAQ 2)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.SendToDeckBottom(Group.CreateGroup(tc),false) end
  end)
  c:RegisterEffect(e1)
end
