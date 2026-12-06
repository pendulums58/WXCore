-- WX24-P2-061 幻竜　ニホンヤモリ
-- 【自】：このシグニがアタックしたとき、対戦相手が《無》を支払わないかぎり、あなたのデッキの上からカードを３枚見る。その中から＜龍獣＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(1-tp,"{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}") then return end
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=g:Filter(aux.ClassFilter(0,RACE_RYUJU),nil)
    if f:GetCount()>0 then
      local a=Duel.SelectCards(tp,f,1,1)
      Duel.RevealCards(a)
      Duel.SendToHand(a)
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
