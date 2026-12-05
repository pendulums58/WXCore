-- WXDi-P09-005 カーニバル　―TI―
-- 【起】《ターン１回》手札を１枚捨てる：ターン終了時まで、このルリグは「【自】《ターン１回》：このルリグがアタックしたとき、以下の３つから１つを選ぶ。①カードを１枚引く。②【エナチャージ１】③対戦相手のシグニ１体を対象とし、それをトラッシュに置く。」を得る。
-- 【起】《ゲーム１回》《赤×0》：対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらを《サーバント　ＺＥＲＯ》にする。
-- （《サーバント　ＺＥＲＯ》はレベル１、＜精元＞、パワー1000、無色で能力を持たないシグニである）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCost(aux.DiscardCost(1))
  e1:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで このルリグが得る
    local h=e:GetHandler()
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    g:SetDeclare(function(e2,tp2) e2:SetLabel(Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      if e2:GetLabel()==2 then Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SZONE,1,1,nil) end
    end)
    g:SetOperation(function(e2,tp2)
      local m=e2:GetLabel()
      if m==0 then Duel.Draw(tp2,1)
      elseif m==1 then Duel.EnaCharge(tp2,1)
      else
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsRelateToEffect(e2) then Duel.SendToTrash(tc,REASON_EFFECT) end
      end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  -- [まで] 걸려 있던 파워 수정·얻은 능력은 이어받지 않는다(FAQ 1·2)
  e2:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.BecomeCopy(tc,aux.SERVANT_ZERO,RESET_PHASE+PHASE_END) end
    end
  end)
  c:RegisterEffect(e2)
end
