-- WXDi-D03-017 羅石　アダマスフィア
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。そのカードがレベル３のシグニの場合、《赤》《赤》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 공개한 카드는 처리 뒤 뒷면으로 돌아간다(덱 맨 위 그대로, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,1)
    local x=top:GetFirst()
    if not x then return end
    Duel.RevealCards(top)
    if not (x:IsSigni() and x:GetLevel()==3) then return end
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.CanPayEna(tp,"{R}{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{R}") then
      aux.GrantKeyword(e,h,EFFECT_ASSASSIN)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
