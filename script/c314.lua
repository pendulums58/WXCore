-- WXDi-P02-005 ゼノ・クラスタ (ピース)
-- 以下の２つから１つを選ぶ。
-- ①カードを１枚引く。このターンに対戦相手の効果によってあなたの手札からカードが１枚以上トラッシュに移動していた場合、代わりにカードを３枚引く。
-- ②【エナチャージ１】をする。このターンに対戦相手の効果によってあなたのエナゾーンからカードが１枚以上トラッシュに移動していた場合、代わりに【エナチャージ３】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 상대 효과로 옮겨진 것만. 내가 고른 것도 상대 효과면 되고, 코스트(에나 지불)는 아니다(FAQ 1~4)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    local moved=Duel.GetMovedByOpp(tp)
    if e:GetLabel()==0 then
      Duel.Draw(tp,moved&4~=0 and 3 or 1)
    else
      Duel.EnaCharge(tp,moved&2~=0 and 3 or 1)
    end
  end)
  c:RegisterEffect(e1)
end
