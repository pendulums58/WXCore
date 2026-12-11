-- WXDi-CP01-003 OBSYDIA SALVAGE
-- このピースを使用する際、使用コストとして追加でエクシード４を支払ってもよい。（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）
-- あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから＜バーチャル＞のシグニを２枚まで対象とし、それらを手札に加える。追加でエクシード４を支払っていた場合、追加であなたのトラッシュから＜バーチャル＞のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(4))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    local tg=Duel.SelectTarget(tp,virtual,tp,LOCATION_TRASH,0,0,2,nil)
    if tg:GetCount()>0 then Duel.SendToHand(tg) end
    if e:GetLabel()==1 then
      local x=Duel.SelectTarget(tp,virtual,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
      if x then Duel.SendToHand(x) end
    end
  end)
  c:RegisterEffect(e1)
end
