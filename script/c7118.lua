-- WXK11-047 サーバント　ＺＺ
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュからカード名に《サーバント》を含むシグニ１枚を対象とし、それを手札に加える。
-- 【出】：あなたのデッキからカード名に《サーバント》を含むシグニ１枚を探してエナゾーンに置き、デッキをシャッフルする。
-- 【起】エナゾーンからそれぞれ名前の異なる、カード名に《サーバント》を含むシグニ１５枚をトラッシュに置く：対戦相手のすべてのシグニと、対戦相手の手札とエナゾーンにあるすべてのカードをトラッシュに置く。
local s,id=GetID()
function s.servant(x) return x:IsSigni() and x:IsSetCard(SET_SERVANT) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.servant,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    Duel.SendToEna(aux.Search(tp,s.servant,1))
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e2)
  -- 코스트는 내 에나 존에서만(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=aux.OnePerName(Duel.GetMatchingGroup(s.servant,tp,LOCATION_ENA,0,nil))
    local names,n={},0
    for x in g:Iter() do
      local ok=true
      for _,y in ipairs(names) do if x:IsSameName(y) then ok=false break end end
      if ok then names[#names+1]=x n=n+1 end
    end
    if chk==0 then return n>=15 end
    Duel.SetSelectCheck(function(sg)
      local seen={}
      for x in sg:Iter() do
        for _,y in ipairs(seen) do if x:IsSameName(y) then return false end end
        seen[#seen+1]=x
      end
      return true
    end)
    Duel.SendToTrash(Duel.SelectCards(tp,g,15,15),REASON_COST)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    g:Merge(Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND+LOCATION_ENA,nil))
    Duel.SendToTrash(g,REASON_EFFECT)
  end)
  c:RegisterEffect(e3)
end
