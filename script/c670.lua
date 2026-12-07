-- WX25-P3-111 聖美　シロヌリ
-- 【出】：対戦相手のレベル２以下のシグニ１体を対象とし、ターン終了時まで、それを白にする。
-- 【起】《無》《ダウン》：このコストでトラッシュに置いたカードと共通する色を持つ対戦相手のパワー5000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_CHANGE_COLOR)
    e1:SetValue(COLOR_WHITE)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetEnaCost("{C}")
  e2:SetCost(aux.SelfDownCost)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local paid=Duel.GetPaidEna():GetFirst()
    Duel.SelectTarget(tp,function(x)
      if not (x:IsSigni() and x:GetPower()<=5000 and paid) then return false end
      for _,k in ipairs(COLORS) do if x:IsColor(k) and paid:IsColor(k) then return true end end
      return false
    end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e2)
end
