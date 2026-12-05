-- WXDi-P11-TK05 黒大幻蟲　アラクネ・パイダ
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計２枚トラッシュに置く
-- 【自】：各アタックフェイズ開始時、ターン終了時まで、【チャーム】が付いている対戦相手のすべてのシグニは能力を失う。
-- 【自】：【チャーム】が付いている対戦相手のシグニ１体がバニッシュされたとき、カードを１枚引く。
-- 【起】《ターン１回》《黒×0》：対戦相手のシグニ１体を対象とし、対戦相手のトラッシュからカード１枚をそれの【チャーム】にする。
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그 덱에서 메인 페이즈에 낸다(FAQ 1)
  aux.AddResonaProc(c,2,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  -- 그때 【チャーム】이 붙어 있는 시그니만, 뒤에 붙거나 떨어져도 그대로(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetCharm()~=nil end,tp,0,LOCATION_SZONE,nil):Iter() do
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetPreviousControler()~=tp and x:IsPreviousCharmed()
  end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or tc:GetCharm() then return end
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_TRASH,nil)
    if g:GetCount()>0 then Duel.Charm(Duel.SelectCards(tp,g,1,1):GetFirst(),tc) end
  end)
  c:RegisterEffect(e3)
end
