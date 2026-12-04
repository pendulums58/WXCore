-- WXDi-P05-068 HAMELN　STEP
-- カードを２枚引き、あなたの手札から《大罠　ハーメルン》を１枚まで場に出す。その後、あなたの《大罠　ハーメルン》１体を対象とし、ターン終了時まで、それは「【常】：このシグニのアタックはこのシグニの効果によって無効にされない。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 「アタックできない」는 무시하지 않는다(FAQ 1). 「無効にされない」는 ハーメルン이 EFFECT_NO_NEGATE로 본다
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local f=function(x) return x:IsSigni() and x:IsCardName(5222) end
    local g=Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil)
    local x=g:GetCount()>0 and Duel.SelectCards(tp,g,0,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    local tc=Duel.SelectTarget(tp,f,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if tc then aux.GrantKeyword(e,tc,EFFECT_NO_NEGATE) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)>0 and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(Group.CreateGroup(tc),false) end
  end)
  c:RegisterEffect(e2)
end
