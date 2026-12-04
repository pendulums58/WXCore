-- WXDi-P06-004 イノセント・ワンピース (ピース)
-- このゲームの間、あなたのセンタールリグは以下の能力を得る。（グロウしても新しいセンタールリグは能力を得たままである）
-- 『【起】《メインフェイズアイコン》《アタックフェイズアイコン》エクシード４（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Stringid(id,0))
    g:SetRange(LOCATION_LRIG)
    g:SetTiming(TIMING_MAIN+TIMING_ATTACK)
    g:SetExceedCost(4)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    g:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e2)) then return end
      -- [まで] ターン終了時まで
      local e3=Effect.CreateEffect(e2:GetHandler())
      e3:SetType(EFFECT_TYPE_SINGLE)
      e3:SetCode(EFFECT_LOSE_ABILITY)
      e3:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(e3)
    end)
    aux.GameCenterGrant(e,tp,g)
  end)
  c:RegisterEffect(e1)
end
