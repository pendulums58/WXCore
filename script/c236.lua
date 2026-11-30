-- PR-371 ダブル・チャクラム
-- アンコール －あなたのセンタールリグの下からカード３枚をルリグトラッシュに置く
-- 以下の３つから１つを選ぶ。
-- ①あなたのデッキの上からカードを２枚見る。その中から１枚を手札に加え、残りをデッキの一番下に置く。
-- ②対戦相手のレベル３以下のシグニ１体を対象とし、それをダウンする。
-- ③対戦相手のレベル５のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- アンコール 코스트는 아츠의 코스트와 같이 낸다. 루리그 트래시에서는 낼 수 없다(FAQ 1·2)
  e1:SetEncoreCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local g=lc and lc:GetUnderGroup() or Group.CreateGroup()
    if chk==0 then return g:GetCount()>=3 end
    Duel.SendToLrigTrash(Duel.SelectCards(tp,g,3,3),REASON_COST)
  end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=3 end,tp,0,LOCATION_SZONE,1,1,nil) end
    if e:GetLabel()==2 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==5 end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m==0 then
      local g=Duel.GetDecktopGroup(tp,2)
      if g:GetCount()==0 then return end
      Duel.ConfirmCards(tp,g)
      Duel.SendToHand(Duel.SelectCards(tp,g,1,1))
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,false) end
      return
    end
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if m==1 then Duel.Down(tc) else Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
