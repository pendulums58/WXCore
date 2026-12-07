-- WX25-P2-026 アイヤイ★クイーン
-- 【自】《自分ターン》：あなたの効果１つによって＜遊具＞のシグニが合計１体以上場に出たとき、対戦相手のシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、それをエナゾーンに置く。
-- 【起】《ゲーム１回》サーカス《緑×0》：あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。あなたのライフクロスをすべて見て、その中からカード１枚を場に出すかエナゾーンに置き、残りをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  -- 한꺼번에 여러 체가 나와도 한 번(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_EFFECT_PLAYED)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return Duel.GetTurnPlayer()==tp and rp==tp
      and eg:Filter(function(x) return x:GetControler()==tp and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{G}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}{C}") then Duel.SendToEna(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
    local life=Duel.GetLifetopGroup(tp,99)
    if life:GetCount()==0 then return end
    Duel.ConfirmCards(tp,life)
    -- 반드시 1장. 스펠이나 낼 수 없는 시그니는 에나로(FAQ 2·3)
    local x=Duel.SelectCards(tp,life,1,1):GetFirst()
    if x:IsSigni() and Duel.CanPutAll(Group.CreateGroup(x),tp) and Duel.SelectOption(tp,x,aux.STR.TO_FIELD,aux.STR.TO_ENA)==0 then
      Duel.PutOnField(x,tp)
    else
      Duel.SendToEna(x,REASON_EFFECT)
    end
    Duel.ShuffleLife(tp)
  end)
  c:RegisterEffect(e2)
end
