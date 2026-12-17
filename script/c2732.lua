-- WX14-072 やり直しの廃和　†ミカエル†
-- 【出】：あなたの手札から＜天使＞のシグニ１枚を公開するか、このシグニを場からトラッシュに置く。この方法で＜天使＞のシグニを公開した場合、あなたのデッキから＜天使＞のシグニ１枚を探してトラッシュに置き、デッキをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and (x:IsClass(0,RACE_TENSHI)) end,tp,LOCATION_HAND,0,nil)
    local h=e:GetHandler()
    if g:GetCount()>0 and Duel.SelectOption(tp,aux.STR.REVEAL_HAND,aux.STR.SELF_TO_TRASH)==0 then
      Duel.RevealCards(Duel.SelectCards(tp,g,1,1))
      local x=aux.Search(tp,function(x) return x:IsSigni() and (x:IsClass(0,RACE_TENSHI)) end,1):GetFirst() if x then Duel.SendToTrash(x,REASON_EFFECT) end aux.ShuffleDeck(tp)
    elseif h:IsLocation(LOCATION_SZONE) then
      Duel.SendToTrash(h,REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
end
