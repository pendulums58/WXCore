-- WX25-P2-093 弍ノ遊　フラフープ
-- 【自】：このシグニがアタックしたとき、そのアタック終了時、あなたのエナゾーンからレベル２以下の＜遊具＞のシグニ１枚を対象とし、場にあるこのシグニをエナゾーンに置いてもよい。そうした場合、それをダウン状態で場に出す。それの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트로 떠났으면 못 한다(FAQ 1). 빈 존 어디든(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h,done=e:GetHandler(),false
    local fid=h:GetFieldID()
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_ATTACK_END)
    e1:SetCondition(function() return not done end)
    e1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      done=true
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetLevel()<=2 end,tp2,LOCATION_ENA,0,1,1,nil)
    end)
    e1:SetOperation(function(e2,tp2)
      local y=Duel.GetFirstTarget()
      if not (y and y:IsRelateToEffect(e2)) or not h:IsLocation(LOCATION_SIGNI) or h:GetFieldID()~=fid or not Duel.SelectYesNo(tp2) then return end
      Duel.SendToEna(h)
      if h:IsLocation(LOCATION_ENA) and y:IsLocation(LOCATION_ENA) then Duel.PutOnField(y,tp2,true,true) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
