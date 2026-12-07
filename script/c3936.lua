-- WX25-P1-079 交差の飛来
-- あなたのデッキの上からカードを５枚見る。その中から＜ウェポン＞のシグニ１枚を場に出し、残りを好きな順番でデッキの一番下に置く。次のあなたのアタックフェイズ開始時、次の対戦相手のターン終了時まで、あなたのクロス状態のすべてのシグニのパワーを＋3000する。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 그때 크로스 상태인 시그니만, 그 뒤 풀려도 남는다(FAQ 1~3)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_WEAPON),nil),0,1)
    if a:GetCount()>0 then for x in a:Iter() do Duel.PutOnField(x,tp) end end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    -- [の間] 「次のあなたのアタックフェイズ開始時」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 end)
    e1:SetOperation(function(e2,tp2)
      for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsCross() end,tp2,LOCATION_SIGNI,0,nil):Iter() do
        -- [まで] 次の対戦相手のターン終了時まで
        aux.AddPower(e,x,3000):SetReset(RESET_PHASE+PHASE_END,2)
      end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(lb)
end
