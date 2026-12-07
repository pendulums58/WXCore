-- WX25-P2-048 ゲッティング・レディ (ピース)
-- あなたのセンタールリグがアップ状態の場合、カードを２枚引く。あなたのすべてのルリグをアップする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 다운이어도 뒷부분은 한다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if lc and lc:IsUp() then Duel.Draw(tp,2) end
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do Duel.Up(x) end
  end)
  c:RegisterEffect(e1)
end
