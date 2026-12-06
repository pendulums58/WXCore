-- WX24-P3-022 エルドラ×マークⅢ　BURST
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に＜水獣＞のシグニがある場合、カードを１枚引き、対戦相手のデッキの一番上を公開する。公開したそのカードが【ライフバースト】を持つ場合、カードを１枚引く。
-- 【起】《ゲーム１回》リクエスト《青×0》：このターンと次のターンの間、あなたのすべての領域にあるカードは【ライフバースト】「カードを１枚引く。その後、対戦相手のシグニ１体を対象とし、手札を２枚捨ててもよい。そうした場合、それをダウンする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_SUIJU),tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local x=aux.RevealTop(tp,1,1-tp):GetFirst()
    if x and x:IsLifeBurst() then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 원래 라이프 버스트가 있는 카드는 둘 다 발동한다(FAQ 1)지만, 코어의 EFFECT_GRANT_LIFEBURST는 라이프 버스트가 없는 카드에만 준다(근사)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local lb=Effect.CreateEffect(e:GetHandler())
    lb:SetType(EFFECT_TYPE_LIFEBURST)
    lb:SetDescription(aux.Stringid(id,0))
    lb:SetOperation(function(e2,tp2)
      Duel.Draw(tp2,1)
      local tc=Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc and Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil):GetCount()>=2 and Duel.SelectYesNo(tp2) then
        Duel.SendToTrash(Duel.SelectDiscard(tp2,2,2),REASON_EFFECT+REASON_DISCARD)
        Duel.Down(tc)
      end
    end)
    -- [の間] このターンと次のターンの間
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GRANT_LIFEBURST)
    e1:SetTargetRange(1,0)
    e1:SetLabelObject(lb)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
