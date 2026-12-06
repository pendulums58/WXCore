-- WX24-P1-001 セイクリッド・フォース
-- 以下の３つから２つまで選ぶ。
-- ①【ルリグバリア】１つを得る。
-- ②対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- ③あなたのデッキの上からカードを７枚見る。その中からカードを２枚まで手札に加え、残りをシャッフルしてデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()&2~=0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then Duel.GainBarrier(tp,1,1) end
    if m&2~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    end
    if m&4~=0 then
      -- 덱이 6장 이하면 있는 만큼 본다(FAQ 2)
      local g=Duel.GetDecktopGroup(tp,7)
      if g:GetCount()==0 then return end
      Duel.ConfirmCards(tp,g)
      local sel=Duel.SelectCards(tp,g,0,2)
      if sel:GetCount()>0 then Duel.SendToHand(sel) end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
    end
  end)
  c:RegisterEffect(e1)
end
