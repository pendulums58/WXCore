-- WX25-P2-017 ララ・ルー”Craft”
-- 【出】：《コードヒート　ウィクロンジャービークル》１枚と《コードヒート　ウィクロンジャーロボ》１枚を公開する。それらのどちらか１枚を対戦相手に見せずに裏向きでルリグデッキに加える。（ゲーム終了時にそのレゾナがルリグデッキにあれば公開する）
local s,id=GetID()
function s.initial_effect(c)
  -- 고른 1장만 루리그 덱에 만든다. 고르지 않은 것도 상대에게 보이지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    if Duel.SelectSecretOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.AddCraft(4074,tp) else Duel.AddCraft(4075,tp) end
  end)
  c:RegisterEffect(e1)
end
