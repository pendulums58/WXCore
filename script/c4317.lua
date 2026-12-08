-- WX26-P1-054 コードラビリンス　デッカサイト
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①ターン終了時まで、対戦相手のすべてのシグニは能力を失う。
-- ②対戦相手のパワー5000以下のシグニ１体を対象とし、《白》を支払ってもよい。そうした場合、それを手札に戻す。それが能力を持たない場合、代わりにそれをトラッシュに置く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==1 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil)
      for tc in g:Iter() do aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
    else
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) and Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) then
        if Duel.PayEna(tp,"{W}") then
          if not tc:HasAbility() then Duel.SendToTrash(tc,REASON_EFFECT)
          else Duel.SendToHand(tc,REASON_EFFECT) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToHand(tc,REASON_EFFECT) end
    else Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(lb)
end
