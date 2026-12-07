-- WX25-P2-007 一体分身
-- このゲームの間、あなたは以下の能力を得る。
-- 『【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりにあなたのエナゾーンからカード１枚と《ガードアイコン》を持つカード１枚をトラッシュに置いてもよい。
-- 【自】：あなたのエナフェイズ開始時、【エナチャージ１】をする。（手札か場からエナゾーンにカードを置く前に【エナチャージ１】をする）』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このゲームの間」: 에나의 《ガードアイコン》 카드 1장 + 에나 1장(《無》로 낸다). 다른 추가 《無》는 그 위에(FAQ 1)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_COST)
    e1:SetLabel(GUARD_COST_ENA_ALT)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:HasGuardIcon() end)
    e1:SetEnaCost("{C}")
    Duel.RegisterEffect(e1,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e2:SetDescription(aux.Ability(id,1))
    e2:SetCode(EVENT_PHASE_START+PHASE_ENA)
    e2:SetCondition(function(e3,tp2) return Duel.GetTurnPlayer()==tp2 end)
    e2:SetOperation(function(e3,tp2) Duel.EnaCharge(tp2,1) end)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
