-- WX25-P2-002 ホワイト・ホール
-- このアーツを使用する際、あなたのルリグデッキからアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《無×3》減る。
-- ターン終了時まで、対戦相手のすべてのシグニは能力を失う。
-- 《リコレクトアイコン》［４枚以上］その後、追加で対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【常】：アタックできない。」を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 줄이려고 놓은 아츠도 리코렉트에 센다(FAQ 1)
  aux.ArtsDiscount(e1,nil,"{C}{C}{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if recollect(tp,4) then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil) end
  end)
  e1:SetOperation(function(e,tp)
    -- 처리할 때 장에 있는 시그니만(FAQ 2)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
    if not recollect(tp,4) then return end
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
