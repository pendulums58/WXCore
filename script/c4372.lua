-- WX26-P1-115 パープル・クレイ
-- あなたのトラッシュから＜微菌＞のシグニ１枚を対象とし、それを場に出す。ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手の感染状態のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。」を得る。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0, RACE_BIKIN) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_TRASH) and Duel.PutOnField(tc,tp) and tc:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【自】を得る
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetCode(EVENT_ATTACK)
      g:SetTarget(function(e2,tp2,eg2,ep2,ev2,re2,r2,rp2,chk2)
        if chk2==0 then return true end
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:IsInfected() end,tp2,0,LOCATION_SZONE,1,1,nil)
      end)
      g:SetOperation(function(e2)
        local t2=Duel.GetFirstTarget()
        if t2 and t2:IsLocation(LOCATION_SZONE) then aux.AddPower(e2,t2,-2000) end
      end)
      tc:GrantEffect(g,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_TRASH) then
      local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
      if m==0 then Duel.SendToHand(tc,REASON_EFFECT)
      else Duel.PutOnField(tc,tp) end
    end
  end)
  c:RegisterEffect(lb)
end
