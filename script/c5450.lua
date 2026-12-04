-- WXDi-P08-068 FAILURE (スペル)
-- このスペルはあなたの場に《羅星姫　タマゴ//メモリア》か《羅星　ノヴァ//メモリア》か《翠魔　バン//メモリア》があるか、対戦相手の手札が１枚以下の場合にしか使用できない。
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()<=1 then return true end
    return Duel.GetMatchingGroup(function(x) return x:IsCardName(5435) or x:IsCardName(716) or x:IsCardName(735) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e2)
end
