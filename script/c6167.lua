-- WXEX2-54 死之遊姫　キングゲーム
-- 【常】：あなたのターンの間、対戦相手はすべての領域にあるシグニの【起】能力を使用できない。
-- 【自】：このシグニがアタックしたとき、対象のあなたの他の＜遊具＞のシグニ１体を場からトラッシュに置いてもよい。そうした場合、あなたのトラッシュからそのシグニよりレベルが１つ低い対象の＜遊具＞のシグニ１枚を場に出す。
-- 【出】《黒》：このシグニをチアガールにする。
-- ライフバースト：あなたのトラッシュから＜遊具＞のシグニを２枚まで手札に加える。
local s,id=GetID()
s.yugu=aux.ClassFilter(0,RACE_YUGU)
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_DISABLE_ABILITY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE+LOCATION_HAND+LOCATION_TRASH+LOCATION_ENA+LOCATION_MDECK)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(ABILITY_IGNITION)
  c:RegisterEffect(e1)
  -- 어느 빈 존이든(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.yugu,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lv=tc:GetLevel()
    if Duel.SendToTrash(tc,REASON_EFFECT)==0 then return end
    local x=Duel.SelectTarget(tp,function(w) return s.yugu(w) and w:GetLevel()==lv-1 end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{B}")
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    local g=Duel.SelectCards(tp,Duel.GetMatchingGroup(s.yugu,tp,LOCATION_TRASH,0,nil),0,2)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
