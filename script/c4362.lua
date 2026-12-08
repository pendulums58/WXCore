-- WX26-P1-104 コードライド　ゴンドラ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜乗機＞のシグニがある場合、以下の２つから１つを選ぶ。
-- ①次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
-- ②あなたのアップ状態のセンタールリグ１体をダウンしてもよい。そうした場合、ターン終了時まで、このシグニは【ランサー（パワー8000以下のシグニ）】を得る。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_JOUKI) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)))
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    if e:GetLabel()==0 then
      do local p=Effect.CreateEffect(e:GetHandler()) p:SetType(EFFECT_TYPE_SINGLE) p:SetCode(EFFECT_UPDATE_POWER) p:SetValue(4000) p:SetReset(RESET_PHASE+PHASE_END,2) h:RegisterEffect(p) end
    else
      local lg=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG,0,nil)
      if lg:GetCount()>0 and Duel.SelectYesNo(tp) then
        local lc=lg:GetFirst()
        if lc then
          Duel.Down(lc,REASON_EFFECT)
          if lc:IsDown() then
            -- [まで] ターン終了時まで【ランサー（パワー8000以下のシグニ）】を得る
            local l=Effect.CreateEffect(h)
            l:SetType(EFFECT_TYPE_SINGLE)
            l:SetCode(EFFECT_LANCER)
            l:SetValue(function(e2,x) return x:GetPower()<=8000 end)
            l:SetReset(RESET_PHASE+PHASE_END)
            h:RegisterEffect(l)
          end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) then
      if Duel.PayEna(tp,"{C}") then Duel.Banish(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(lb)
end
