-- WXDi-P11-070 FEVER
-- このスペルを使用する際、使用コストとして追加でエクシード７を支払ってもよい。（あなたのルリグの下からカードを合計７枚ルリグトラッシュに置く）
-- あなたのデッキの上からカードを３枚見る。その中から好きな枚数のカードを好きな順番でデッキの一番下に置き、残りを好きな順番でデッキの一番上に戻す。追加でエクシード７を支払っていた場合、カードを２枚引く。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(7))
  -- 앞의 3장 보기를 처리한 뒤 2장 뽑는다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local bottom=Duel.SelectCards(tp,g,0,g:GetCount())
      local top=g:Filter(function(x) return not bottom:IsContains(x) end,nil)
      if bottom:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,bottom),false) end
      if top:GetCount()>0 then aux.ToDeckTopInOrder(tp,top) end
    end
    if e:GetLabel()==1 then Duel.Draw(tp,2) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)>0 and tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e2)
end
