-- WXEX2-35 幻竜姫　ギガノド
-- 【自】《ターン１回》：あなたのターンの間、あなたの＜龍獣＞のシグニが対戦相手のシグニ１体をバニッシュしたとき、対戦相手のエナゾーンからそのシグニをトラッシュに置く。
-- 【自】：このシグニがアタックしたとき、対戦相手は《無》を支払ってもよい。そうしなかった場合、対戦相手のライフクロス１枚をクラッシュする。
-- 【出】《赤》：このシグニをチアガールにする。
-- ライフバースト：対戦相手のエナゾーンからカード１枚を対象とし、それをトラッシュに置く。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local b=Duel.GetBanisher()
    local x=eg:GetFirst()
    return Duel.GetTurnPlayer()==tp and b and b:GetControler()==tp and b:IsSigni() and b:IsClass(0,RACE_RYUJU) and x and x:GetOwner()~=tp
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x and x:IsLocation(LOCATION_ENA) then Duel.SendToTrash(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local p=1-tp
    if Duel.CanPayEna(p,"{C}") and Duel.SelectYesNo(p) then
      Duel.SendToTrash(Duel.SelectEnaCost(p,"{C}"),REASON_COST)
    else
      Duel.Crush(1-tp,1)
    end
  end)
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{R}")
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e9)
end
