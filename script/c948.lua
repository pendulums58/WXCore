-- SPDi43-25 アンストッパブル　Dr.タマゴ
-- 【自】：このルリグがアタックしたとき、対戦相手のすべてのシグニをダウンし凍結する。
-- 【起】《ゲーム１回》インフレーション《青×0》：各プレイヤーは自分のデッキの一番上のカードを公開する。この方法で公開されたシグニのレベルの合計が３以下の場合、カードを４枚引く。レベルの合計が４の場合、対戦相手は自分のルリグデッキからカード１枚をルリグトラッシュに置く。レベルの合計が５以上の場合、対戦相手は手札を４枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      Duel.Down(x)
      Duel.Freeze(x)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,1)
    g:Merge(Duel.GetDecktopGroup(1-tp,1))
    if g:GetCount()>0 then Duel.RevealCards(g) end
    -- 스펠은 0(FAQ 2). 3 이하면 공개한 카드도 뽑는 4장에 들어간다(FAQ 1)
    local n=0
    for x in g:Iter() do if x:IsSigni() then n=n+x:GetLevel() end end
    if n<=3 then Duel.Draw(tp,4)
    elseif n==4 then
      -- 크래프트는 카드가 아니다(FAQ 3)
      local l=Duel.GetMatchingGroup(function(x) return not x:IsType(TYPE_CRAFT) end,1-tp,LOCATION_LDECK,0,nil)
      if l:GetCount()>0 then Duel.SendToLrigTrash(Duel.SelectCards(1-tp,l,1,1),REASON_EFFECT) end
    else aux.Discard(1-tp,4) end
  end)
  c:RegisterEffect(e2)
end
