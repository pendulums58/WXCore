-- WX24-P2-022 あきら☆らっきー
-- 【自】：このルリグがアタックしたとき、あなたの＜遊具＞のシグニ１体を場からデッキの一番下に置いてもよい。そうした場合、カードを１枚引き、対戦相手が手札を３枚捨てないかぎり、対戦相手にダメージを与える。
-- 【起】《ゲーム１回》ぶっとばす！《青×0》：あなたの手札が対戦相手より多い場合、対戦相手のシグニ１体を対象とし、それをバニッシュする。あなたの手札が対戦相手より少ない場合、対戦相手は手札を３枚捨てる。
local s,id=GetID()
local function hands(tp) return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount(),Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount() end
function s.initial_effect(c)
  -- 효과 데미지라 【ガード】로 막을 수 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_YUGU),tp,LOCATION_SIGNI,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(Duel.SelectCards(tp,g,1,1),false)
    Duel.Draw(tp,1)
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp) then
      Duel.SendToTrash(Duel.SelectDiscard(1-tp,3,3),REASON_EFFECT+REASON_DISCARD)
    else
      Duel.Damage(1-tp)
    end
  end)
  c:RegisterEffect(e1)
  -- 같으면 아무 일도 없다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local a,b=hands(tp)
    if a>b then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    local a,b=hands(tp)
    if a>b then
      aux.BanishOp(e,tp)
    elseif a<b then
      aux.Discard(1-tp,3)
    end
  end)
  c:RegisterEffect(e2)
end
