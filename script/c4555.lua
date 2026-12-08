-- WXDi-CP02-004 ゲヘナ学園風紀委員会
-- 【使用条件】【ドリームチーム】黒のルリグを１体以上含む
-- 【使用条件】このゲームの間にあなたが《連邦生徒会》か《クロノス報道部》を使用している
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。あなたのトラッシュから《ガードアイコン》を持たないシグニを３枚まで対象とし、それらを手札に加える。対戦相手のデッキの上からカードを８枚トラッシュに置く。
-- その後、あなたのルリグの下からカードを合計４枚ルリグトラッシュに置いてもよい。そうした場合、好きな生徒１人との絆を獲得する。
local s,id=GetID()
local function cond(e,tp)
  if Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
  return Duel.GetUsedCards(tp,true):Filter(function(x) return x:IsCardName(4556) or x:IsCardName(4557) end,nil):GetCount()>=1
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetCondition(cond)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tg=Duel.GetTargets()
    local add=Group.CreateGroup()
    for tc in tg:Iter() do
      if tc:IsRelateToEffect(e) then
        if tc:IsLocation(LOCATION_SIGNI) and tc:GetControler()==1-tp then aux.AddPower(e,tc,-8000)
        elseif tc:IsLocation(LOCATION_TRASH) and tc:GetControler()==tp then add:AddCard(tc) end
      end
    end
    if add:GetCount()>0 then Duel.SendToHand(add) end
    Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,8),REASON_EFFECT)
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
