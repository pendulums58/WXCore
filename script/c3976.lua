-- WX25-P2-001 スター・ダスト
-- このゲームの間、あなたは以下の能力を得る。
-- 『【常】：対戦相手は追加で《無》を支払わないかぎり【ガード】ができない。
-- 【起】《ターン１回》手札から《ガードアイコン》を持つシグニを１枚捨てる：【ルリグバリア】１つを得る。』
local s,id=GetID()
local function guard_signi(x) return x:IsSigni() and x:HasGuardIcon() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このゲームの間」 플레이어가 얻는 【常】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_COST)
    e1:SetLabel(GUARD_COST_ENA)
    e1:SetTargetRange(0,1)
    e1:SetValue(1)
    Duel.RegisterEffect(e1,tp)
    -- 【起】는 센터 루리그에 준다(그로우해도 새 센터가 얻는다). 《ターン１回》는 플레이어 것이라 이 능력 하나로 센다
    local used=-1
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Ability(id,1))
    g:SetRange(LOCATION_LRIG)
    g:SetCondition(function() return used~=Duel.GetTurnCount() end)
    g:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return Duel.GetMatchingGroup(guard_signi,tp2,LOCATION_HAND,0,nil):GetCount()>0 end
      used=Duel.GetTurnCount()
      Duel.SendToTrash(Duel.SelectDiscard(tp2,1,1,guard_signi),REASON_COST+REASON_DISCARD)
    end)
    -- 여러 개 얻을 수 있다(FAQ 1)
    g:SetOperation(function(e2,tp2) Duel.GainBarrier(tp2,1,1) end)
    aux.GameCenterGrant(e,tp,g)
  end)
  c:RegisterEffect(e1)
end
