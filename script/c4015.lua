-- WX25-P2-050 カーニバル　ー選ー
-- 【自】《ターン１回》：あなたのルリグ１体がアタックしたとき、以下の３つから１つを選ぶ。①カードを１枚引く。②【エナチャージ１】③対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
-- 【出】：カードを１枚引くか【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()==tp and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG))
  end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==2 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m==0 then Duel.Draw(tp,1)
    elseif m==1 then Duel.EnaCharge(tp,1)
    else
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
end
