-- WXDi-P04-037 羅星姫　オリオン
-- 【常】：対戦相手のターンの間、対戦相手のシグニが場を離れる場合、代わりにトラッシュに置かれる。
-- 【自】：対戦相手のターン終了時、カードを１枚引く。
-- 【起】手札からレベル１のシグニを１枚捨てる：対戦相手のすべてのシグニを凍結する。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 옮기는 수단은 그대로라 「効果によって…移動しない」는 막는다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  e1:SetValue(function(e,x,from,to)
    if Duel.GetTurnPlayer()==e:GetHandlerPlayer() then return nil end
    if x:GetControler()==e:GetHandlerPlayer() or from&LOCATION_SZONE==0 or to==LOCATION_TRASH or to&LOCATION_SZONE~=0 then return nil end
    return LOCATION_TRASH
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(aux.DiscardCost(1,function(x) return x:IsSigni() and x:GetLevel()==1 end))
  e3:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do Duel.Freeze(x) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e4)
end
