-- WXDi-D02-21 コード２４３４　宇志海いちご
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。そのカードが＜バーチャル＞のシグニの場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  -- 공개한 카드는 덱 위에 그대로 있어 그것을 뽑는다. 아니면 뒷면으로 돌리고 끝(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:Filter(aux.ClassFilter(0,RACE_VIRTUAL),nil):GetCount()>0 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
