-- WXDi-P00-018 ウムル＝クリアー
-- 【出】：あなたは手札をすべて捨て、捨てたカードの枚数に１を加えた枚数のカードを引く。対戦相手は手札をすべて捨て、捨てたカードの枚数から１を引いた枚数のカードを引く。
-- 【出】《無》：対戦相手のルリグ１体を対象とし、それを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 0장이면 1장 뽑는다. 덱이 모자라면 그만큼만, 리프레시 뒤 더 뽑지 않는다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local n=Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),REASON_EFFECT+REASON_DISCARD)
    Duel.Draw(tp,n+1)
    local m=Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil),REASON_EFFECT+REASON_DISCARD)
    if m>1 then Duel.Draw(1-tp,m-1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e2)
end
