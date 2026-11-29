-- WXEX2-58 羅星　カエルム
-- 【自】：このシグニがアタックしたとき、対象のあなたのレゾナ１体と同じレベルの対象の対戦相手のシグニ１体を手札に戻す。
-- 【自】：あなたのメインフェイズの間、あなたのレゾナ１体が場に出たとき、《白》を支払ってもよい。そうした場合、このカードをトラッシュから場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 정면을 패로 돌리면 대미지(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local a=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsType(TYPE_RESONA) end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if not a then return end
    local lv=a:GetLevel()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:GetControler()~=tp and x:IsRelateToEffect(e) then Duel.SendToHand(x,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  -- 트래시에 있을 때만(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetRange(LOCATION_TRASH)
  e2:SetEnaCost("{W}")
  e2:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN
      and eg:Filter(function(x) return x:GetControler()==tp and x:IsType(TYPE_RESONA) end,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
end
