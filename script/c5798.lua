-- WXDi-P14-023 ミルルン☆ウェルカム
-- 【出】：カードを３枚引く。あなたは手札からスペルを１枚捨てないかぎり手札を２枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 스펠이 있어도 2장 버리기를 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local sp=function(x) return x:IsType(TYPE_SPELL) end
    if Duel.GetMatchingGroup(sp,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,sp),REASON_EFFECT+REASON_DISCARD)
    else
      aux.Discard(tp,2)
    end
  end)
  c:RegisterEffect(e1)
end
