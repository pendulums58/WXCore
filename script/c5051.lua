-- WXDi-P03-002 G-G-G (ピース)
-- 【使用条件】あなたの場に緑のルリグがいる
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】：あなたのターンの間、あなたのルリグがグロウしたとき、それがそのターンであなたの最初のグロウである場合、【エナチャージ１】をする。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_GREEN) end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】. 센터·어시스트 모두, 그 뒤 녹색이 없어져도 남는다(FAQ 1·2)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EVENT_GROW)
    e1:SetCondition(function(e2,tp2,eg,ep) return ep==tp and Duel.GetTurnPlayer()==tp and Duel.GetGrowCount(tp)==1 end)
    e1:SetOperation(function() Duel.EnaCharge(tp,1) end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
