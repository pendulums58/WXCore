-- WX25-P1-106 幻怪　フランケン
-- 【自】：このシグニがアタックしたとき、このターンにあなたがアーツを使用していた場合、対戦相手のデッキの上からカードを３枚トラッシュに置く。
-- ライフバースト：このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。（デッキが２枚以下の場合は置き換えられない）
local s,id=GetID()
function s.initial_effect(c)
  local k1=Effect.CreateEffect(c)
  k1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  k1:SetDescription(aux.Ability(id,0))
  k1:SetCode(EVENT_ATTACK)
  k1:SetCondition(function(e,tp) return Duel.GetArtsUsedCount(tp)>0 end)
  k1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,3),REASON_EFFECT)
  end)
  c:RegisterEffect(k1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」 덱이 2장 이하면 대신하지 못한다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetLabel(3)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(lb)
end
