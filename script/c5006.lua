-- WXDi-P02-036 羅星姫　カシオペヤ
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを４枚公開する。その中にレベル１のシグニが３枚以上ある場合、次の対戦相手のターン終了時まで、このシグニのパワーは＋3000され、このシグニは【シャドウ（シグニ）】を得る。この効果で公開したカードを好きな順番でデッキの一番下に置く。
-- 【自】：あなたのメインフェイズ開始時、対戦相手のシグニ１体を対象とし、《白》《無》を支払ってもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=aux.RevealTop(tp,4)
    if g:GetCount()==0 then return end
    if g:Filter(function(x) return x:IsSigni() and x:GetLevel()==1 end,nil):GetCount()>=3 and h:IsLocation(LOCATION_SZONE) then
      aux.AddPower(e,h,3000):SetReset(RESET_PHASE+PHASE_END,2)  -- [まで] 次の対戦相手のターン終了時まで
      -- 시그니의 라이프 버스트도 막는다(FAQ 2)
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_SHADOW)
      e1:SetValue(function(e2,x) return x:IsSigni() end)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      h:GrantEffect(e1)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{W}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{W}{C}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
