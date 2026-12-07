-- WX25-P2-004 全砲全開
-- このアーツを使用する際、あなたのルリグデッキからアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《無×3》減る。
-- ターン終了時まで、対戦相手のすべてのシグニは「【自】：このシグニがアタックしたとき、《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
-- 《リコレクトアイコン》［４枚以上］追加で、ターン終了時まで、あなたは「【常】《相手ターン》：シグニアタックステップの間、対戦相手は１以上のエナコストを支払えない。」を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.ArtsDiscount(e1,nil,"{C}{C}{C}")
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] ターン終了時まで. 다른 「アタックしたとき」와 순서는 고른다(FAQ 3)
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2,tp2)
        local me=e2:GetHandler()
        if Duel.CanPayEna(tp2,"{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}") then return end
        if me:IsLocation(LOCATION_SIGNI) then Duel.Banish(me) end
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(g)
    end
    if not recollect(tp,4) then return end
    -- [の間] ターン終了時まで あなたが得る【常】《相手ターン》(FAQ 2·4)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Stringid(id,1))
    e1:SetCode(EFFECT_NO_ENA_PAY)
    e1:SetTargetRange(0,1)
    e1:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetOwnerPlayer() and Duel.GetStep()==STEP_SIGNI_ATTACK end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
