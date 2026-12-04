-- WXDi-P06-006 Garden of Singularity (ピース)
-- カードを１枚引く。このゲームの間、あなたは以下の能力を得る。
-- 『【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりに手札を３枚捨ててもよい。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 근사: 【ガード】를 패 3장으로 대신하는 것은 코어의 가드 처리에 아직 없다(뽑기만 한다)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
