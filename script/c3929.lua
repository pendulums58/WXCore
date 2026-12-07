-- WX25-P1-072 小左砲　ウスピー
-- 《クロスアイコン》《爆右砲　セイデル》か《小右砲 エペナナ》の左（この条件を満たしているなら、それらはクロス状態である）
-- 【クロス自】《ターン１回》：このシグニが《ヘブン》したとき、対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- （クロス状態のシグニがアタックしたとき、アタックしたシグニとクロスしているシグニがダウン状態なら、それらは《ヘブン》する）
local s,id=GetID()
function s.initial_effect(c)
  aux.AddCross(c,3933,CROSS_LEFT)
  aux.AddCross(c,3930,CROSS_LEFT)
  local h1=Effect.CreateEffect(c)
  h1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  h1:SetDescription(aux.Ability(id,1))
  h1:SetCode(EVENT_HEAVEN)
  h1:SetRange(LOCATION_SIGNI)
  h1:SetCountLimit(1)
  h1:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) end)
  h1:SetTarget(aux.BanishPowerTarget(5000))
  h1:SetOperation(function(e,tp)
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(h1)
end
