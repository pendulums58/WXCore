-- WX26-P1-001 ホーリー・アミュレット
-- ベット―《コインアイコン》《コインアイコン》《コインアイコン》 / あなたがベットしていた場合、このアーツの使用コストは《無×1》減る。
-- 【シグニバリア】１つと【ルリグバリア】１つを得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetBet(3)
  e1:SetBetCost("{W}")
  e1:SetOperation(function(e,tp)
    Duel.GainBarrier(tp,0,1)
    Duel.GainBarrier(tp,1,1)
  end)
  c:RegisterEffect(e1)
end
