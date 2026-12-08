-- WXDi-CP02-101 浅黄ムツキ
-- 【出】エナゾーンから＜ブルアカ＞のカード１枚をトラッシュに置く：あなたのデッキの上からカードを３枚トラッシュに置く。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法でデッキからトラッシュに置かれた＜ブルアカ＞のシグニのレベルの合計１につき－1000する。
-- 【絆常】：このシグニのパワーは＋4000される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    local sum=0
    if g:GetCount()>0 then
      Duel.SendToTrash(g,REASON_EFFECT)
      for x in g:Iter() do
        if x:IsSigni() and ba(x) then sum=sum+x:GetLevel() end
      end
    end
    local opp=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,nil)
    if opp:GetCount()>0 then
      local tc=Duel.SelectCards(tp,opp,1,1):GetFirst()
      if tc and sum>0 then aux.AddPower(e,tc,-1000*sum) end -- [まで]
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(4000)
  c:RegisterEffect(e2)
end
