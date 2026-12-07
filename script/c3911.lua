-- WX25-P1-053 参ノ遊姫　ブロックトイ
-- 【自】：このシグニがアタックしたとき、そのアタック終了時、あなたのデッキの一番上を公開する。そのカードがシグニの場合、このシグニを場から手札に戻してもよい。そうした場合、そのシグニをダウン状態で場に出す。そのシグニの【出】能力は発動しない。
-- 【出】《白》：あなたのデッキの上からカードを４枚見る。その中からシグニ１枚を場に出し、残りを好きな順番でデッキの一番上に戻す。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- 「アタック終了時」는 배틀·크러시와 그 트리거가 끝난 뒤(FAQ 2). 빈 존 어디에나(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local fid=h:GetFieldID()
    -- [まで] 「そのアタック終了時」
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_ATTACK_END)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2,eg) local a=eg:GetFirst() return a and a:GetFieldID()==fid end)
    e1:SetOperation(function(e2,tp2)
      local x=aux.RevealTop(tp2,1):GetFirst()
      if not (x and x:IsSigni() and h:IsLocation(LOCATION_SIGNI) and h:GetFieldID()==fid) or not Duel.SelectYesNo(tp2) then return end
      Duel.SendToHand(h)
      if h:IsLocation(LOCATION_HAND) and x:IsLocation(LOCATION_MDECK) then Duel.PutOnField(x,tp2,true,true) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}")
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),1,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then aux.ToDeckTopInOrder(tp,rest) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
