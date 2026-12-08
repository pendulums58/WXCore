-- WX26-P1-096 大罠　テンハリツキ
-- 【起】《ダウン》：カードを１枚引き、あなたの手札からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置する。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》《コインアイコン》：対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then
      local pick=Duel.SelectCards(tp,hg,0,1):GetFirst()
      if pick then Duel.SetMagicBox(pick,tp) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(3)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
end
