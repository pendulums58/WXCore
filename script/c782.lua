-- WXDi-P02-023 タタカイススム　バン
-- 【チーム】＜うちゅうのはじまり＞
-- 【チーム出】：対戦相手は自分のシグニ１体を選びエナゾーンに置く。
-- 【自】：あなたのアタックフェイズ開始時、このルリグの下にカードが５枚以上ある場合、【エナチャージ１】をする。７枚以上ある場合、あなたのレベル３の緑のシグニ１体を対象とし、ターン終了時まで、それは【ランサー】を得る。
-- 【起】《ゲーム１回》《緑×0》：あなたの他のルリグの下にあるすべてのカードをこのルリグの下に置く。
local s,id=GetID()
s.team="うちゅうのはじまり"
function s.initial_effect(c)
  -- 장의 시그니만 고른다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToEna(Duel.SelectCards(1-tp,g,1,1)) end
  end)
  c:RegisterEffect(e1)
  -- 7장 이상이면 둘 다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():GetUnderGroup():GetCount()>=5 end)
  e2:SetOperation(function(e,tp)
    local n=e:GetHandler():GetUnderGroup():GetCount()
    if n<5 then return end
    Duel.EnaCharge(tp,1)
    if n<7 then return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==3 and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if tc then aux.GrantKeyword(e,tc,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Group.CreateGroup()
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ASSIST,0,nil):Iter() do g:Merge(x:GetUnderGroup()) end
    if g:GetCount()>0 then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e3)
end
