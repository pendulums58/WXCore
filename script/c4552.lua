-- WXDi-CP02-001 ティーパーティー
-- 【使用条件】【ドリームチーム】白のルリグを１体以上含む
-- 【使用条件】このゲームの間にあなたが《連邦生徒会》か《クロノス報道部》を使用している
-- あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。【シグニバリア】１つを得る。
-- その後、あなたのルリグの下からカードを合計４枚ルリグトラッシュに置いてもよい。そうした場合、好きな生徒１人との絆を獲得する。
local s,id=GetID()
local function cond(e,tp)
  if Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
  return Duel.GetUsedCards(tp,true):Filter(function(x) return x:IsCardName(4556) or x:IsCardName(4557) end,nil):GetCount()>=1
end
local function under_bond(tp)
  local u=Group.CreateGroup()
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
    for y in x:GetUnderGroup():Iter() do u:AddCard(y) end
  end
  if u:GetCount()>=4 and Duel.SelectYesNo(tp) then
    if Duel.SendToLrigTrash(Duel.SelectCards(tp,u,4,4),REASON_EFFECT)==4 then aux.GainBond(tp) end
  end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetCondition(cond)
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,nil,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    Duel.GainBarrier(tp,0,1)
    under_bond(tp)
  end)
  c:RegisterEffect(e1)
end
