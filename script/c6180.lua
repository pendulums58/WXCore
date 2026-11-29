-- WXEX2-67 羅植　バンブー
-- 【出】《緑》：このシグニをチアガールにする。
-- 【起】《ターン１回》《緑》：あなたのデッキから＜植物＞のシグニ１枚を探して場に出し、デッキをシャッフルする。ターン終了時まで、あなたのすべての＜植物＞のシグニのパワーを＋4000する。
local s,id=GetID()
s.plant=aux.ClassFilter(0,RACE_SHOKUBUTSU)
function s.initial_effect(c)
  aux.AddCheer(c,aux.Ability(id,0),"{G}")
  -- 이 효과로 나온 것까지(그 뒤에 나온 것은 아니다. FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{G}")
  e2:SetOperation(function(e,tp)
    local x=aux.Search(tp,s.plant,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
    -- [まで] ターン終了時まで
    for y in Duel.GetMatchingGroup(s.plant,tp,LOCATION_SZONE,0,nil):Iter() do aux.AddPower(e,y,4000) end
  end)
  c:RegisterEffect(e2)
end
