-- PR-Di007 ウィーアー　WIXOSS！ (ピース)
-- 対戦相手はあなたと握手をしてもよい。握手をした場合、各プレイヤーはカードを３枚引く。握手をしなかった場合、あなたはカードを１枚引き【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 握手는 상대가 「예」를 고르는 것으로(근사: 실제 악수 대신)
  e1:SetOperation(function(e,tp)
    if Duel.SelectYesNo(1-tp) then
      Duel.Draw(tp,3)
      Duel.Draw(1-tp,3)
    else
      Duel.Draw(tp,1)
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(e1)
end
