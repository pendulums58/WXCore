-- WXDi-P12-047 羅輝石　シークラ//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが《ディソナアイコン》で対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【自】：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、あなたの場に《炎妖舞　花代・惨》がいる場合、対戦相手が《無》を支払わないかぎり、そのカードのライフバーストは発動しない。
-- ライフバースト：カードを２枚引き【エナチャージ１】をする。
local s,id=GetID()
-- 1체만이어도 그것이 ディソナ면 된다(FAQ 1)
function s.all(tp)
  local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not x:IsSetCard(SET_DISSONA) end,nil):GetCount()==0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and s.all(tp) and Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()>=2
  end)
  e1:SetOperation(function(e,tp)
    local en=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if en:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,en,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 크러시 1장마다 발동한다. 그 카드의 라이프 버스트는 상대가 낼 때만(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_CRUSHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep)
    return ep~=tp and Duel.GetCrusher()==e:GetHandler() and Duel.GetMatchingGroup(function(x) return x:IsCardName(5634) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp,eg)
    for x in eg:Iter() do Duel.SetBurstCost(x,"{C}",1-tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e3)
end
