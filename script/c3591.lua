-- WX24-P4-009 落葉帰根
-- あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルする。このターン、あなたのライフクロスが対戦相手のシグニによってクラッシュされる場合、代わりにあなたのデッキの上からカードを１０枚トラッシュに置いてもよい。（デッキが９枚以下の場合は置き換えられない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
    if g:GetCount()>0 then Duel.SendToDeckShuffle(g,tp) else aux.ShuffleDeck(tp) end
    -- [の間] 「このターン」 크러시마다 묻는다. 【ダブルクラッシュ】도 한 번에 대신(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EFFECT_CRUSH_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:GetControler()~=tp end)
    e1:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return Duel.GetMatchingGroup(nil,tp2,LOCATION_MDECK,0,nil):GetCount()>=10 end
      Duel.SendToTrash(Duel.GetDecktopGroup(tp2,10),REASON_EFFECT)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
