-- WX26-P1-088 爆発の鷲掴
-- あなたの＜乗機＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。①対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。②あなたのセンタールリグ１体を対象とし、それをアップする。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0, RACE_JOUKI) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【自】を得る
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetCode(EVENT_ATTACK)
      g:SetTarget(function(e2,tp2,eg2,ep2,ev2,re2,r2,rp2,chk2)
        if chk2==0 then return true end
        local m=Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1))
        e2:SetLabel(m)
        if m==0 then
          Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp2,0,LOCATION_SZONE,1,1,nil)
        else
          Duel.SelectTarget(tp2,nil,tp2,LOCATION_LRIG,0,1,1,nil)
        end
      end)
      g:SetOperation(function(e2)
        local t2=Duel.GetFirstTarget()
        if e2:GetLabel()==0 then
          if t2 and t2:IsLocation(LOCATION_SZONE) then Duel.Banish(t2,REASON_EFFECT) end
        else
          if t2 and t2:IsLocation(LOCATION_LRIG) then Duel.Up(t2) end
        end
      end)
      tc:GrantEffect(g,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
