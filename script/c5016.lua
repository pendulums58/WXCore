-- WXDi-P02-050 聖天　キルケー
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 없어도 뽑는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e1)
end
