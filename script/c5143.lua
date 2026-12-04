-- WXDi-P04-028 開けし扉　アト＝トレ
-- 【自】：あなたのアタックフェイズ開始時、あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋5000する。
-- 【出】：あなたのトラッシュから《ガードアイコン》を持たないシグニを２枚まで対象とし、それらをエナゾーンに置く。
-- 【起】《ゲーム１回》エナゾーンからそれぞれ共通するクラスを持たないシグニ７枚をトラッシュに置く：対戦相手のすべてのシグニをエナゾーンに置き、【エナチャージ２】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToEna(g) end
  end)
  c:RegisterEffect(e2)
  -- 7장 모두 서로 클래스를 나누지 않는다. ＜精像：悪魔＞와 ＜奏像：悪魔＞는 다른 클래스(FAQ 1·2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
    if chk==0 then return s.NoCommonPick(g,7) end
    Duel.SetSelectCheck(function(x) return x:GetCount()~=7 or aux.NoCommonClass(x) end)
    Duel.SendToTrash(Duel.SelectCards(tp,g,7,7),REASON_COST)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToEna(g) end
    Duel.EnaCharge(tp,2)
  end)
  c:RegisterEffect(e3)
end
-- g에서 서로 공통하는 클래스가 없는 n장을 고를 수 있는가(되돌아가며 찾는다)
function s.NoCommonPick(g,n)
  local list={}
  for x in g:Iter() do list[#list+1]=x end
  local used={}
  local function go(i,k)
    if k==0 then return true end
    if #list-i+1<k then return false end
    for j=i,#list do
      local ok=true
      for _,cl in ipairs(list[j]:GetClasses()) do if used[cl] then ok=false break end end
      if ok then
        for _,cl in ipairs(list[j]:GetClasses()) do used[cl]=true end
        if go(j+1,k-1) then return true end
        for _,cl in ipairs(list[j]:GetClasses()) do used[cl]=nil end
      end
    end
    return false
  end
  return go(1,n)
end
