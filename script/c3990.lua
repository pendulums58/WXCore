-- WX25-P2-018 ララ・ルー”Third”
-- 【自】：あなたのアタックフェイズ開始時、あなたの＜電機＞のシグニ１体を対象とし、以下の２つから１つを選ぶ。①ターン終了時まで、それを覚醒状態にする。②《赤》《無》を支払ってもよい。そうした場合、ターン終了時まで、それは【ダブルクラッシュ】を得る。
-- 【起】《ゲーム１回》アンチェイン《ダウン》：あなたの赤のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは【アサシン】と【シャドウ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      Duel.Awaken(tc,true)  -- ターン終了時まで(턴이 끝나면 풀린다)
    elseif Duel.CanPayEna(tp,"{R}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{C}") then
      aux.GrantKeyword(e,tc,EFFECT_DOUBLE_CRUSH)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(aux.SelfDownCost)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    for _,code in ipairs{EFFECT_ASSASSIN,EFFECT_SHADOW} do
      -- [まで] 次の対戦相手のターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(code)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      tc:GrantEffect(e1)
    end
  end)
  c:RegisterEffect(e2)
end
