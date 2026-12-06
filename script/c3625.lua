-- WX24-P4-045 大罠　カードマジック
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをライフクロスに加える。この方法でカードをライフクロスに加えた場合、ターン終了時まで、このシグニは【ダブルクラッシュ】を得る。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 정면을 라이프로 보내면 그대로 데미지, 2장 크러시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}{C}") then return end
    Duel.SendToLife(tc,REASON_EFFECT)
    local h=e:GetHandler()
    if tc:IsLocation(LOCATION_LIFE) and h:IsLocation(LOCATION_SIGNI) then aux.GrantKeyword(e,h,EFFECT_DOUBLE_CRUSH) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e2)
end
