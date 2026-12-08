-- WXDi-CP02-060 陸八魔アル
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーをあなたのトラッシュにある＜ブルアカ＞のカード１枚につき－1000する。
-- 【出】：あなたのデッキの上からカードを３枚トラッシュに置く。この方法でトラッシュに置かれたシグニのレベルがすべて同じ場合、あなたは手札をすべて捨てる。
-- 【絆常】：【シャドウ（レベル２以下のシグニ）】
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.CanPayEna(tp,"{B}")
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    if not Duel.PayEna(tp,"{B}") then return end
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local n=Duel.GetMatchingGroup(ba,tp,LOCATION_TRASH,0,nil):GetCount()
    if n>0 then aux.AddPower(e,tc,-1000*n) end -- [まで]
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.SendToTrash(g,REASON_EFFECT)
    local lv,same,cnt=nil,true,0
    for x in g:Iter() do
      if x:IsSigni() then
        cnt=cnt+1
        if lv==nil then lv=x:GetLevel()
        elseif x:GetLevel()~=lv then same=false end
      end
    end
    -- シグニが1枚以上ありレベルがすべて同じ場合のみ(FAQ 5/6)
    if cnt>0 and same then
      local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
      if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
    end
  end)
  c:RegisterEffect(e2)
  -- [の間] 【絆常】 【シャドウ（レベル２以下のシグニ）】
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_SHADOW)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(aux.BondCon())
  e3:SetValue(function(e,from) return from:IsSigni() and from:GetLevel()<=2 end)
  c:RegisterEffect(e3)
end
