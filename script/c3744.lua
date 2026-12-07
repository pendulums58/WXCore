-- WX25-CP1-032 超無敵鉄甲「虎丸」降下!!!
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。
-- ②対戦相手のシグニを２体まで対象とし、あなたのエナゾーンから＜ブルアカ＞のカード２枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、それらは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function ena_pay(tp,n)
  local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
  if g:GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT)==n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) else Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 then return end
    -- ②는 대상을 고른 뒤 에나에서 낼지 정한다. 둘 다 시그니여도 된다(FAQ)
    if e:GetLabel()==1 and not ena_pay(tp,2) then return end
    g=g:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    -- [まで] ターン終了時まで. 그 시그니 자신의 「アタックしたとき」와는 좋아하는 순서로(FAQ 1)
    for x in g:Iter() do
      local a=Effect.CreateEffect(e:GetHandler())
      a:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      a:SetDescription(aux.Stringid(id,2))
      a:SetCode(EVENT_ATTACK)
      a:SetOperation(function(e2)
        local h=e2:GetHandler()
        if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e2,h,-20000) end
      end)
      a:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(a)
    end
  end)
  c:RegisterEffect(e1)
end
