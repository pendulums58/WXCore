-- WX24-P4-105 羅菌 ミカヅキモ
-- 【自】：このシグニがアタックしたとき、対戦相手の手札を１枚見ないで選び、公開させる。あなたの場にそのカードと共通する色を持つルリグがいる場合、そのカードを捨てさせる。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil),1,1):GetFirst()
    if not x then return end
    Duel.RevealCards(Group.CreateGroup(x))
    local share=Duel.GetMatchingGroup(function(l)
      for _,k in ipairs(COLORS) do if l:IsColor(k) and x:IsColor(k) then return true end end
      return false
    end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
    if share then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
end
