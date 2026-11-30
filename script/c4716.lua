-- WXDi-D02-09LA 【アシスト】とこ　レベル１
-- 【出】：あなたのデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュから＜バーチャル＞のシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 「その後」의 대상은 3장을 트래시에 둔 뒤에 고른다(FAQ 1)
  e1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    local g=Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_VIRTUAL),tp,LOCATION_TRASH,0,0,2,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
end
