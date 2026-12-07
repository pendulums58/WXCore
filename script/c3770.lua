-- WX25-CP1-061 和泉元エイミ
-- 【自】：あなたのターン終了時、あなたの手札から＜ブルアカ＞のカードを３枚まで公開してもよい。次の対戦相手のターン終了時まで、このシグニのパワーをこの方法で公開したカード１枚につき＋2000する。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.SelectCards(tp,Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil),0,3)
    if g:GetCount()==0 then return end
    Duel.RevealCards(g)
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(2000*g:GetCount())
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(4000)
  c:RegisterEffect(eb)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e3)
end
