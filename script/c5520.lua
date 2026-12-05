-- WXDi-P10-005 共宴の巫女　リメンバ・ディナー
-- 【自】：このルリグがアタックしたとき、対戦相手のシグニ１体を対象とし、それをダウンし凍結する。
-- 【起】《ターン１回》《白×0》：あなたのデッキの上からカードを３枚見る。その中からカード１枚を手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ゲーム１回》《白×0》：次の対戦相手のターン終了時まで、対戦相手のセンタールリグとすべてのシグニは能力を失う。（この能力の使用後に場に出たルリグやシグニはこの効果の影響を受けない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,3,nil,1,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  -- [まで] 그때의 센터·시그니만. 그로우한 새 센터는 아니다(FAQ 1). 「ターン終了時」 트리거도 발동하지 않는다(FAQ 2)
  e3:SetOperation(function(e,tp)
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if lc then g:AddCard(lc) end
    for x in g:Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END,n)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e3)
end
