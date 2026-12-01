-- WXDi-P03-023 天翔　ノヴァ
-- 【チーム】＜うちゅうのはじまり＞
-- 【チーム出】：対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- 【自】：このルリグがアタックしたとき、このルリグの下にカードが５枚以上ある場合、あなたのトラッシュから《ガードアイコン》を持つシグニを１枚まで対象とし、それをデッキの一番上に置く。７枚以上ある場合、追加でカードを１枚引く。
-- 【起】《ゲーム１回》《白×0》：あなたの他のルリグの下にあるすべてのカードをこのルリグの下に置く。
local s,id=GetID()
s.team="うちゅうのはじまり"
function s.initial_effect(c)
  -- 낼 때 팀이면 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- 7장 이상이면 5장 쪽을 먼저, 그다음 1장 뽑기(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e) return e:GetHandler():GetUnderGroup():GetCount()>=5 end)
  e2:SetOperation(function(e,tp)
    local n=e:GetHandler():GetUnderGroup():GetCount()
    if n<5 then return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
    if tc then Duel.SendToDeckPosition(tc,1) end
    if n>=7 then Duel.Draw(tp,1) end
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
