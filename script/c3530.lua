-- WX24-P3-036 アンチ・スペル・バツ
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、それをダウンする。
-- ②スペル１つを対象とし、それのコストの合計１につき《無》を支払ってもよい。そうした場合、それの効果を打ち消す。このターンにあなたが《アンチ・スペル・バツ》を使用したのが一度目の場合、このカードをルリグデッキに戻してもよい。（コストの合計とは、カードの左上のエナコストの数字の合計である。例えばコストが《白×1》《無×2》の場合、コストの合計は３である）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
      return
    end
    -- 컷인할 스펠이 없으면(어택 페이즈) 낼 수 없고 돌아가지도 않는다(FAQ 1)
    local sp=Duel.GetCutinSpell()
    if not sp then return end
    local cost=string.rep("{C}",sp:GetCostTotal())
    if not (Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost)) then return end
    Duel.NegateSpell()
    local h=e:GetHandler()
    local used=Duel.GetUsedCards(tp):Filter(function(x) return x:IsCardName(id) end,nil):GetCount()
    if used<=1 and h:IsLocation(LOCATION_CHECK) and Duel.SelectYesNo(tp) then Duel.SendToLrigDeck(h) end
  end)
  c:RegisterEffect(e1)
end
