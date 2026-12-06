-- WX24-P4-089 ダーク・ペネトレイト
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－7000する。あなたの場にレベル４以上のルリグがいる場合、追加で対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。
local s,id=GetID()
local function lv4(tp) return Duel.GetMatchingGroup(function(x) return x:GetLevel()>=4 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end
function s.initial_effect(c)
  -- 같은 시그니를 둘 다 대상으로 해도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    local b=lv4(tp) and Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() or nil
    if a then aux.AddPower(e,a,-7000) end
    if b then aux.AddPower(e,b,-2000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-15000) end
  end)
  c:RegisterEffect(e2)
end
