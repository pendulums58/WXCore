-- WXDi-CP02-002 セミナー
-- 【使用条件】【ドリームチーム】青のルリグを１体以上含む
-- 【使用条件】このゲームの間にあなたが《連邦生徒会》か《クロノス報道部》を使用している
-- 対戦相手のルリグ１体を対象とし、それを凍結する。カードを４枚引く。
-- その後、あなたのルリグの下からカードを合計４枚ルリグトラッシュに置いてもよい。そうした場合、好きな生徒１人との絆を獲得する。
local s,id=GetID()
local function cond(e,tp)
  if Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLUE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
  return Duel.GetUsedCards(tp,true):Filter(function(x) return x:IsCardName(4556) or x:IsCardName(4557) end,nil):GetCount()>=1
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetCondition(cond)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
    Duel.Draw(tp,4)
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
