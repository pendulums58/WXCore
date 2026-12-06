-- WXDi-P14-TK02 フェゾーネマジック・烈火
-- （このスペルはあなたのメインフェイズにルリグデッキから使用できる）
-- （クラフトであるスペルは、使用後にゲームから除外される）
-- 対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
