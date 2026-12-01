-- WXDi-P03-001 SONG　OF　WIXOSS (ピース)
-- 【使用条件】あなたの場に青のルリグがいる
-- カードを３枚引く。次のあなたのターン終了時、手札を２枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_BLUE) end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    -- 내 턴에 쓰면 그 턴 종료 시, 상대 턴이면 다음 내 턴 종료 시. 모자라면 있는 만큼, 다음에 다시 버리지 않는다(FAQ 1~3)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetCondition(function() return Duel.GetTurnPlayer()==tp end)
    e1:SetOperation(function() aux.Discard(tp,2) end)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 1 or 2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
