-- SPDi07-07 ガッツ　Dr.タマゴ
-- 【チーム】＜うちゅうのはじまり＞
-- 【チーム出】：カードを１枚引く。対戦相手は手札を１枚捨てる。
-- 【自】：このルリグがアタックしたとき、このルリグの下にカードが５枚以上ある場合、カードを１枚引く。７枚以上ある場合、追加で対戦相手は手札を１枚捨てる。
-- 【起】《ゲーム１回》《青×0》：あなたの他のルリグの下にあるすべてのカードをこのルリグの下に置く。
local s,id=GetID()
s.team="うちゅうのはじまり"
function s.initial_effect(c)
  -- 팀이면 반드시 발동(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local n=e:GetHandler():GetUnderGroup():GetCount()
    if n>=5 then Duel.Draw(tp,1) end
    if n>=7 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local g=Group.CreateGroup()
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ASSIST,0,nil):Iter() do g:Merge(x:GetUnderGroup()) end
    if g:GetCount()>0 then Duel.PutUnder(e:GetHandler(),g) end
  end)
  c:RegisterEffect(e3)
end
