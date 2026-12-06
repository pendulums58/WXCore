-- WXDi-P16-057 凶翠魔姫　ウリス//THE DOOR
-- 【自】《ターン１回》：あなたが《コインアイコン》を１枚以上支払ったとき、以下の２つから１つを選ぶ。①あなたのトラッシュから＜闘争派＞のシグニ１枚を対象とし、それをエナゾーンに置く。②あなたのエナゾーンからシグニ１枚を対象とし、それを手札に加える。
-- 【自】：このシグニがアタックしたとき、このターンにあなたが《コインアイコン》を合計３枚以上支払っていた場合、対戦相手のシグニ１体を対象とし、《黒》《緑》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_COIN_PAID)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) return ep==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,s.tou,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToEna(tc,REASON_EFFECT) end
    else
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetCoinsPaid(tp)>=3 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.CanPayEna(tp,"{B}{G}{C}")) or not Duel.SelectYesNo(tp) then return end
    if (Duel.PayEna(tp,"{B}{G}{C}")) and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
