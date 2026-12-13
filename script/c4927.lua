-- WXDi-P01-026 バン＝ビッグバン
-- 【出】：各プレイヤーは自分のシグニゾーンとトラッシュにあるすべてのカードをデッキに加えてシャッフルする。その後、各プレイヤーは自分のデッキの上からカードを７枚見て、その中から好きな枚数のシグニを場に出し、残りをトラッシュに置く。それらのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- FAQ 1: 턴 플레이어 → 비턴 플레이어 순서로 낼 시그니를 정하고(상대에게는 장수만), 그 뒤 턴 플레이어 → 비턴 플레이어 순서로 존을 정해 낸다.
  -- 동시에 내는 대신 그 순서로 들어간다(이 효과로 나온 시그니의 【出】는 발동하지 않는다)
  e1:SetOperation(function(e,tp)
    local turn=Duel.GetTurnPlayer()
    for _,p in ipairs({turn,1-turn}) do
      local g=Duel.GetMatchingGroup(nil,p,LOCATION_SZONE+LOCATION_TRASH,0,nil)
      Duel.SendToDeckShuffle(g,p)
      if g:GetCount()==0 then aux.ShuffleDeck(p) end
    end
    local look,chosen={},{}
    for _,p in ipairs({turn,1-turn}) do
      look[p]=Duel.GetDecktopGroup(p,7)
      Duel.ConfirmCards(p,look[p])
      Duel.SetSelectCheck(function(sg) return Duel.CanPutAll(sg,p) end)
      chosen[p]=Duel.SelectCards(p,look[p]:Filter(Card.IsSigni,nil),0,3)
    end
    for _,p in ipairs({turn,1-turn}) do
      for x in chosen[p]:Iter() do Duel.PutOnField(x,p,true) end
      local rest=look[p]:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
