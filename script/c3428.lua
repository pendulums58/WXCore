-- WX24-P2-005 ロック・オン
-- カードを２枚引く。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたの手札１枚につき－2000する。
-- 《リコレクトアイコン》［４枚以上］追加で対戦相手の手札を２枚見ないで選び、捨てさせる。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 마이너스할 때의 패 장수로 정한다(FAQ 1)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()
    if tc and n>0 then aux.AddPower(e,tc,-2000*n) end
    if not recollect(tp,4) then return end
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,math.min(2,h:GetCount()),2),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
end
