-- WXEX2-73 盗賊の誘惑　ウァレフォル
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたのトラッシュにある＜悪魔＞のシグニ１種類につき－1000する。
-- 【起】あなたの場にある【チャーム】１枚をトラッシュに置く：あなたのトラッシュからこのシグニを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 이름이 다른 것만 센다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local list={}
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_AKUMA),tp,LOCATION_TRASH,0,nil):Iter() do
      local dup=false
      for _,y in ipairs(list) do if x:IsSameName(y) then dup=true break end end
      if not dup then list[#list+1]=x end
    end
    local tc=Duel.GetFirstTarget()
    if #list>0 and tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-1000*#list) end
  end)
  c:RegisterEffect(e1)
  -- 트래시에 있는 이 카드만 쓴다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_TRASH)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Group.CreateGroup()
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
      if x:GetCharm() then g:AddCard(x:GetCharm()) end
    end
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
end
