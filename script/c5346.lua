-- WXDi-P07-023 みこみこ☆きらっきら
-- 【出】：カードを３枚引き、手札を２枚捨てる。このターンに対戦相手の効果によってあなたの手札からカードが１枚以上トラッシュに移動していた場合、代わりにカードを５枚引き、手札を２枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱이 모자라면 있는 만큼 뽑고 2장 버린다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,Duel.GetMovedByOpp(tp)&4~=0 and 5 or 3)
    aux.Discard(tp,2)
  end)
  c:RegisterEffect(e1)
end
