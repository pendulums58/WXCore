-- WX25-P3-058 羅菌姫　Mデスサイズ
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、対戦相手の【みこみこ親衛隊】を好きな数取り除いてもよい。ターン終了時まで、それのパワーをこの方法で取り除いた【みこみこ親衛隊】１つにつき－8000する。
-- 【起】《ターン２回》手札から＜微菌＞のシグニを１枚捨てる：あなたの場に《みこみこ☆さんさんおせおせ》がいる場合、対戦相手は【みこみこ親衛隊】１つを得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local have=aux.ShinseitaiCount(1-tp)
    if have==0 then return end
    local n=Duel.AnnounceNumber(tp,0,have)
    if n==0 then return end
    aux.RemoveShinseitai(1-tp,n)
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000*n) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(2)
  e2:SetCost(aux.DiscardCost(1,aux.ClassFilter(0,RACE_BIKIN)))
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(function(x) return x:IsCardName(4099) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 then aux.GainShinseitai(e,1-tp) end
  end)
  c:RegisterEffect(e2)
end
