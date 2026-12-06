-- WXDi-P13-072 羅原　ミルルン//ディソナ
-- 【常】：各ターン、対戦相手が最初に使用するスペルの使用コストは《無×1》増える。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 각 턴 상대가 처음 쓰는 스펠의 코스트 《無》+1(이 턴에 상대가 아직 스펠을 쓰지 않았을 때). 라이프 버스트 발동은 사용이 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_REDUCE_COST)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  e1:SetTarget(function(e,x) return x:IsType(TYPE_SPELL) end)
  e1:SetCondition(function(e) return Duel.GetSpellsUsedCount(1-e:GetHandlerPlayer())==0 end)
  e1:SetEnaCost("{C}")
  e1:SetValue(-1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsType(TYPE_LRIG) end,tp,0,LOCATION_SZONE+LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] このターン. 그것이 어택할 때마다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e3,tp3,eg) return eg:GetFirst()==tc end)
    e1:SetOperation(function()
      local p=1-tp
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(p) and aux.Discard(p,3)>=3 then return end
      Duel.NegateAttack()
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
