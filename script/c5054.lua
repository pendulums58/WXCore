-- WXDi-P03-005 RHAPSODY　PARTY (ピース)
-- このピースを使用する際、使用コストとして追加でエクシード４を支払ってもよい。（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）
-- あなたのデッキの上からカードを５枚見る。その中から《ガードアイコン》を持たないシグニを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。追加でエクシード４を支払っていた場合、代わりにその中から《ガードアイコン》を持たないシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(4))
  -- 덱이 모자라면 있는 만큼(FAQ 2)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sg=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and not x:HasGuardIcon() end,nil),0,e:GetLabel()==1 and 2 or 1)
    if sg:GetCount()>0 then
      Duel.RevealCards(sg)
      Duel.SendToHand(sg)
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
