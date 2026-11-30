-- WXDi-P01-048 羅星　アルファルド
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。そのカードがレベル１のシグニの場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  -- 공개한 카드를 그대로 뽑는다. 아니면 뒷면으로 돌린다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==1 end,nil):GetCount()>0 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
