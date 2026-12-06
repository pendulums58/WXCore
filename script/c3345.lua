-- WX24-P1-002 シャイニング・クロック
-- 対戦相手のルリグかシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- 《リコレクトアイコン》［４枚以上］追加で対戦相手のシグニを１体まで対象とし、ターン終了時まで、それは能力を失う。
local s,id=GetID()
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    s.a=Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil):GetFirst()
    s.b=recollect(tp,4) and Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,1,nil):GetFirst() or nil
  end)
  -- 위에서부터 처리: 같은 시그니면 얻은 「アタックできない」도 잃는다(FAQ 2)
  e1:SetOperation(function(e,tp)
    if s.a and s.a:IsRelateToEffect(e) then aux.GrantKeyword(e,s.a,EFFECT_CANNOT_ATTACK) end
    if s.b and s.b:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      s.b:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
end
