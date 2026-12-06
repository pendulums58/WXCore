-- WX24-P4-085 凶魔　アンドレアルフス
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上のカードをトラッシュに置いてもよい。この方法でトラッシュに置かれたシグニのレベル１につき対戦相手のデッキの上からカードを１枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not x or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(x,REASON_EFFECT)
    if x:IsLocation(LOCATION_TRASH) and x:IsSigni() and x:GetLevel()>0 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,x:GetLevel()),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
