-- WX24-P1-053 羅石　アクロアイト
-- 【自】：あなたのターン終了時、このターンにあなたが手札を１枚以上捨てていた場合、あなたのデッキの上からカードを３枚見る。その中から＜宝石＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetDiscardedCount(tp)>0 end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=g:Filter(aux.ClassFilter(0,RACE_HOUSEKI),nil)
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
