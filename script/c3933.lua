-- WX25-P1-076 爆右砲　セイデル
-- 《クロスアイコン》《轟中砲　ヘッケラ》か《小左砲　ウスピー》の右
-- 【クロス自】《ターン１回》：このシグニが《ヘブン》したとき、対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddCross(c,3912,CROSS_RIGHT)
  aux.AddCross(c,3929,CROSS_RIGHT)
  local h1=Effect.CreateEffect(c)
  h1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  h1:SetDescription(aux.Ability(id,1))
  h1:SetCode(EVENT_HEAVEN)
  h1:SetRange(LOCATION_SIGNI)
  h1:SetCountLimit(1)
  h1:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) end)
  h1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
    if g:GetCount()>=2 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(h1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(aux.BanishPowerTarget(8000))
  lb:SetOperation(function(e,tp)
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(lb)
end
