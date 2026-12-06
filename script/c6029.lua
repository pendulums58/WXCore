-- WXDi-P16-091 羅菌　M・ジョーギ
-- 【チーム】＜きゅるきゅるーん☆＞
-- 【チーム自】：あなたのアタックフェイズ開始時、対戦相手は《無》を支払わないかぎり、手札を１枚捨てる。
-- 【常】：あなたの場に＜きゅるきゅるーん☆＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.IsTeam(tp,"きゅるきゅるーん☆") end)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(1-tp,"{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}") then return end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CHANGE_COLOR)
  e2:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e2:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"きゅるきゅるーん☆") end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
end
