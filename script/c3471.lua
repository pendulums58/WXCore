-- WX24-P2-057 コードラビラント　ルーブル
-- 【常】：アタックフェイズの間、あなたの場に《エニグマ/メイデン　イオナ》がいるかぎり、このシグニの正面のシグニのパワーを－3000する。
-- 【常】：あなたのアタックフェイズの間、あなたの場に他の＜迷宮＞のシグニがあるかぎり、このシグニの正面のシグニのパワーを－4000する。
-- 【出】：対戦相手の場にあるすべてのシグニを好きなように配置し直す。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 둘 다면 －7000. 【出】로 옮긴 시그니도 그 자리에서(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(0,LOCATION_SIGNI)
  e1:SetCondition(function(e)
    return Duel.GetPhase()==PHASE_ATTACK and Duel.GetMatchingGroup(function(x) return x:IsCardName(3446) end,e:GetHandlerPlayer(),LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,x) return e:GetHandler():GetFrontCard()==x end)
  e1:SetValue(-3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetTargetRange(0,LOCATION_SIGNI)
  e2:SetCondition(function(e)
    local tp,h=e:GetHandlerPlayer(),e:GetHandler()
    return Duel.GetPhase()==PHASE_ATTACK and Duel.GetTurnPlayer()==tp
      and Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_MEIKYU) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e2:SetTarget(function(e,x) return e:GetHandler():GetFrontCard()==x end)
  e2:SetValue(-4000)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp) Duel.Rearrange(tp,1-tp,false) end)
  c:RegisterEffect(e3)
end
