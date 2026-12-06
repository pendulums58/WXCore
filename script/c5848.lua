-- WXDi-P14-079 電音部　黒鉄たま
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、あなたのエナゾーンから＜電音部＞のシグニ３枚をトラッシュに置いてもよい。そうした場合、それを手札に戻す。
-- 【出】手札を１枚捨てる：あなたのデッキの上からカードを５枚見る。その中から《電音部　白金煌》か《電音部　灰島銀華》を１枚まで公開し手札に加え、＜電音部＞のシグニを１枚までエナゾーンに置き、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(s.denon,tp,LOCATION_ENA,0,nil):GetCount()>=3) or not Duel.SelectYesNo(tp) then return end
    if (Duel.SendToTrash(Duel.SelectCards(tp,Duel.GetMatchingGroup(s.denon,tp,LOCATION_ENA,0,nil),3,3),REASON_EFFECT)==3) and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- 손에 넣기·에나에 두기는 각각 임의(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(aux.DiscardCost(1))
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local h=Duel.SelectCards(tp,g:Filter(function(x) return x:IsCardName(5847) or x:IsCardName(5849) end,nil),0,1)
    if h:GetCount()>0 then
      Duel.RevealCards(h)
      Duel.SendToHand(h)
    end
    local en=Duel.SelectCards(tp,g:Filter(function(x) return s.denon(x) and x:IsLocation(LOCATION_MDECK) end,nil),0,1)
    if en:GetCount()>0 then Duel.SendToEna(en,REASON_EFFECT) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
