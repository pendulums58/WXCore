-- WX25-P2-006 ダンシング・ソード
-- このアーツを使用する際、あなたのルリグデッキからアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《無×3》減る。
-- このターン、あなたがシグニによってダメージを受ける場合、代わりに手札を１枚捨ててもよい。
-- 《リコレクトアイコン》［４枚以上］追加で、ターン終了時まで、対戦相手のすべてのシグニは「【自】《ターン１回》：このシグニがアタックしたとき、対戦相手はカードを１枚引く。」を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.ArtsDiscount(e1,nil,"{C}{C}{C}")
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このターン」 시그니에 의한 데미지마다 묻는다
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() end)
    e1:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil):GetCount()>0 end
      Duel.SendToTrash(Duel.SelectDiscard(tp2,1,1),REASON_EFFECT+REASON_DISCARD)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    if not recollect(tp,4) then return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] ターン終了時まで. 「対戦相手」는 그 시그니의 상대 = 이 아츠를 쓴 플레이어(FAQ 2)
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetCountLimit(1)
      g:SetOperation(function(e2,tp2) Duel.Draw(1-tp2,1) end)
      g:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end
