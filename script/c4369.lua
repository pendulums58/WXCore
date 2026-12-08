-- WX26-P1-112 羅菌　クリソゲヌム
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜微菌＞のシグニがある場合、対戦相手のデッキの上からカードを３枚トラッシュに置く。
-- ライフバースト：このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。（デッキが２枚以下の場合は置き換えられない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_BIKIN) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,3)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    -- [の間] 次にダメージを受ける場合、代わりにデッキの上から３枚トラッシュ
    local ds=Effect.CreateEffect(e:GetHandler())
    ds:SetType(EFFECT_TYPE_FIELD)
    ds:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    ds:SetProperty(EFFECT_FLAG_NEXT_USE)
    ds:SetTargetRange(1,0)
    ds:SetLabel(3)
    ds:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(ds,tp)
  end)
  c:RegisterEffect(lb)
end
