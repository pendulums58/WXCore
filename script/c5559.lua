-- WXDi-P10-063 INVESTIGATE
-- あなたのデッキの上からカードを３枚見る。その中から１枚を手札に加え、残りを好きな順番でデッキの一番上に戻す。このスペルをチェックゾーンからあなたの《コードオーダー　エルドラ//メモリア》１体の下に置いてもよい。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,3,nil,1,1,true)
    if rest:GetCount()>0 then aux.ToDeckTopInOrder(tp,rest) end
    local me=e:GetHandler()
    local hosts=Duel.GetMatchingGroup(function(x) return x:IsCardName(5543) end,tp,LOCATION_SZONE,0,nil)
    if not me:IsLocation(LOCATION_CHECK) or hosts:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.PutUnder(Duel.SelectCards(tp,hosts,1,1):GetFirst(),me)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
