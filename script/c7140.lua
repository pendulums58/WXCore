-- WXK11-069 ドライ＝インフル
-- 【自】：このシグニがアタックしたとき、対戦相手のレベル３以下のシグニ１体を対象とし、場にあるシグニの下にあるカードと場にあるシグニに付いているカードが合計３枚以上の場合、それをエナゾーンに置く。
-- 【出】：対戦相手のトラッシュから対象のカード１枚を、下にカードがない対象の対戦相手のシグニ１体の下に置く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のパワー12000以上のシグニ１体を対象とし、それをバニッシュする。②【エナチャージ１】
local s,id=GetID()
-- 양쪽 장 시그니의 아래 카드와 붙은 카드(【アクセ】·【チャーム】). 【トラップ】·【シード】는 아니다(FAQ 1·2)
function s.count()
  local n=0
  for x in Duel.GetMatchingGroup(Card.IsSigni,0,LOCATION_SZONE,LOCATION_SZONE,nil):Iter() do
    n=n+x:GetUnderGroup():GetCount()+x:GetAcceCount()+(x:GetCharm() and 1 or 0)
  end
  return n
end
function s.initial_effect(c)
  -- 「バニッシュされない」로 막지 못한다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.count()>=3 then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_TRASH,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetUnderGroup():GetCount()==0 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local card,host
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:IsLocation(LOCATION_TRASH) then card=x else host=x end
      end
    end
    if card and host and host:GetUnderGroup():GetCount()==0 then Duel.PutUnder(host,card) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=12000 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    else
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(e3)
end
