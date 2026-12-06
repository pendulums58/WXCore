-- WX24-P2-071 幻闘竜　グリアナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜龍獣＞のシグニがある場合、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、対戦相手が《無》《無》《無》を支払わないかぎり、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 무색(サーバント ＃)도 공통하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    local h=e:GetHandler()
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_RYUJU) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=aux.CenterColor(1-tp)
    Duel.SelectTarget(tp,function(x) return x:GetColor()&col==0 end,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(10000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and not (Duel.CanPayEna(1-tp,"{C}{C}{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}{C}{C}")) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
