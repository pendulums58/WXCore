-- WXDi-P01-026 バン＝ビッグバン
-- 【出】：各プレイヤーは自分のシグニゾーンとトラッシュにあるすべてのカードをデッキに加えてシャッフルする。その後、各プレイヤーは自分のデッキの上からカードを７枚見て、その中から好きな枚数のシグニを場に出し、残りをトラッシュに置く。それらのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 근사: FAQ 1은 턴 플레이어부터 장수를 정하고 존을 공개로 정한 뒤 동시에 낸다. 여기서는 턴 플레이어부터 차례로 고르고 낸다
  e1:SetOperation(function(e,tp)
    local turn=Duel.GetTurnPlayer()
    for _,p in ipairs({turn,1-turn}) do
      local g=Duel.GetMatchingGroup(nil,p,LOCATION_SZONE+LOCATION_TRASH,0,nil)
      Duel.SendToDeckShuffle(g,p)
      if g:GetCount()==0 then aux.ShuffleDeck(p) end
    end
    for _,p in ipairs({turn,1-turn}) do
      local g=Duel.GetDecktopGroup(p,7)
      Duel.ConfirmCards(p,g)
      while true do
        local x=Duel.SelectCards(p,g:Filter(function(y) return y:IsSigni() and y:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
        if not x or not Duel.PutOnField(x,p,true) then break end
      end
      local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
