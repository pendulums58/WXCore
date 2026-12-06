-- WXDi-P14-067 コードメイズ　ムジカ//フェゾーネ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－2000する。あなたの場にあるシグニがそれぞれ共通する色を持たない場合、代わりにターン終了時まで、それのパワーを－3000する。
local s,id=GetID()
-- 「あなたの場にあるシグニがそれぞれ共通する色を持たない」: 어느 두 체도 색을 함께 갖지 않는다(1체뿐이어도, FAQ 1)
function s.apart(tp)
  local cols={}
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do cols[#cols+1]=x:GetColor() end
  for i=1,#cols do for j=i+1,#cols do if cols[i]&cols[j]~=0 then return false end end end
  return true
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{C}") then return end
    if tc:IsRelateToEffect(e) then aux.AddPower(e,tc,s.apart(tp) and -3000 or -2000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
