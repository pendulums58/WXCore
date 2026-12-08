-- WXDi-CP02-003 覆面水着団
-- 【使用条件】【ドリームチーム】緑のルリグを１体以上含む
-- 【使用条件】このゲームの間にあなたが《連邦生徒会》か《クロノス報道部》を使用している
-- あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルし、あなたのデッキの上からカードを５枚見る。その中からカードを好きな枚数手札に加え、残りをエナゾーンに置く。
-- その後、あなたのルリグの下からカードを合計４枚ルリグトラッシュに置いてもよい。そうした場合、好きな生徒１人との絆を獲得する。
local s,id=GetID()
local function cond(e,tp)
  if Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_GREEN) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
  return Duel.GetUsedCards(tp,true):Filter(function(x) return x:IsCardName(4556) or x:IsCardName(4557) end,nil):GetCount()>=1
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetCondition(cond)
  e1:SetOperation(function(e,tp)
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local sg=Duel.SelectCards(tp,g,0,g:GetCount())
      local rest=g:Filter(function(x) return not sg:IsContains(x) end,nil)
      if sg:GetCount()>0 then Duel.SendToHand(sg) end
      if rest:GetCount()>0 then Duel.SendToEna(rest,REASON_EFFECT) end
    end
    local u=Group.CreateGroup()
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      for y in x:GetUnderGroup():Iter() do u:AddCard(y) end
    end
    if u:GetCount()>=4 and Duel.SelectYesNo(tp) then
      if Duel.SendToLrigTrash(Duel.SelectCards(tp,u,4,4),REASON_EFFECT)==4 then aux.GainBond(tp) end
    end
  end)
  c:RegisterEffect(e1)
end
