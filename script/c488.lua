-- WX21-Re20 ＤＹＮＡＭＩＴＥ
-- あなたのデッキの上からカードを２枚見る。その中から１枚をチェックゾーンに置き、残りを手札に加える。この方法でチェックゾーン置いたカードのライフバーストを発動する。そのカードがチェックゾーンを離れる場合、代わりにトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    local rest=g:Filter(function(c) return c~=x end,nil)
    if rest:GetCount()>0 then Duel.SendToHand(rest) end
    if not (x and Duel.SendToCheck(x)>0) then return end
    -- 체크 존을 떠날 때는 대신 트래시로
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetValue(aux.REDIRECT.CHECK_TO_TRASH)
    x:RegisterEffect(e1)
    if x:IsLifeBurst() then Duel.FireLifeBurst(x) else Duel.SendToTrash(x,REASON_RULE) end
  end)
  c:RegisterEffect(e1)
end
