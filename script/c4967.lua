-- WXDi-P01-082 羅星　ホロロジウム
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。その後、そのカードがレベル１のシグニの場合、あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。この方法でシグニを手札に加えた場合、手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 공개는 강제. 공개한 카드는 뒷면으로 돌린다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==1 end,nil):GetCount()==0 then return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc and Duel.SendToHand(tc)>0 then aux.Discard(tp,1) end
  end)
  c:RegisterEffect(e1)
end
