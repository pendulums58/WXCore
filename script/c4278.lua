-- WX26-P1-004 爆踏炎蹴
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、このシグニをバニッシュする。」を得る。
-- ②対戦相手のシグニ１体を対象とし、あなたのライフクロス１枚をクラッシュする。そうした場合、それをバニッシュする。
-- 《リコレクトアイコン》［４枚以上］追加でこのターン、あなたは対戦相手のルリグからのダメージによってゲームに敗北しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      if m==0 then
        -- [まで] ターン終了時まで【自】を得る
        local g=Effect.CreateEffect(e:GetHandler())
        g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
        g:SetCode(EVENT_ATTACK)
        g:SetOperation(function(e2)
          local h=e2:GetHandler()
          if h:IsLocation(LOCATION_SZONE) then Duel.Banish(h) end
        end)
        tc:GrantEffect(g,RESET_PHASE+PHASE_END)
      else
        if Duel.Crush(tp,1):GetCount()>0 and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc) end
      end
    end
    if Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=4 then
      -- [の間] このターン、対戦相手のルリグからのダメージで敗北しない
      local e0=Effect.CreateEffect(e:GetHandler())
      e0:SetType(EFFECT_TYPE_FIELD)
      e0:SetCode(EFFECT_CANNOT_LOSE)
      e0:SetTargetRange(1,0)
      e0:SetTarget(function(e2,x) return x:GetControler()~=e2:GetOwnerPlayer() and x:IsType(TYPE_LRIG) end)
      e0:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e0,tp)
    end
  end)
  c:RegisterEffect(e1)
end
