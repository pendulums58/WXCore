-- WX25-P1-101 幻怪　ゴーレム
-- 【常】：あなたのトラッシュに＜怪異＞のシグニが３枚以上あるかぎり、このシグニは【シャドウ（パワー5000以下のシグニ）】を得る。（このシグニは対戦相手のパワー5000以下のシグニによって対象にされない）
-- 【自】：あなたのターン終了時、このターンにあなたがアーツを使用していた場合、あなたのデッキの上からカードを３枚トラッシュに置いてもよい。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KAII),e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()>=3 end)
  e1:SetValue(function(e,x) return x:IsSigni() and x:GetPower()<=5000 end)
  c:RegisterEffect(e1)
  local t2=Effect.CreateEffect(c)
  t2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  t2:SetDescription(aux.Ability(id,1))
  t2:SetCode(EVENT_TURN_END)
  t2:SetRange(LOCATION_SIGNI)
  t2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetArtsUsedCount(tp)>0 end)
  t2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_MDECK,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT) end
  end)
  c:RegisterEffect(t2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then aux.AddPower(e,tc,-12000) end
  end)
  c:RegisterEffect(lb)
end
