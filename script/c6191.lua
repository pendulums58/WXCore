-- WXEX2-78 ツヴァイ＝フミン
-- 【自】《ターン１回》：あなたの＜毒牙＞のシグニ１体が【起】能力のコストとして場からトラッシュに置かれたとき、あなたのトラッシュからそのシグニと同じレベルの《ツヴァイ＝フミン》以外の＜毒牙＞のシグニ１枚を対象とし、それを手札に加える。
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－1000する。
local s,id=GetID()
s.dokuga=aux.ClassFilter(0,RACE_DOKUGA)
function s.initial_effect(c)
  -- 그 【起】를 다 처리한 뒤(FAQ 1). 코스트로 놓인 그 시그니도 된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_COST~=0 and re and re:IsAbilityType(ABILITY_IGNITION)
      and eg:Filter(function(x) return s.dokuga(x) and x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_SZONE) end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lv=eg:Filter(function(x) return s.dokuga(x) and x:GetOwner()==tp end,nil):GetFirst():GetLevel()
    Duel.SelectTarget(tp,function(x) return s.dokuga(x) and x:GetLevel()==lv and not x:IsCardName(id) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-1000) end
  end)
  c:RegisterEffect(e2)
end
