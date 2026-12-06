-- WX24-P3-052 幻闘水姫　ナマコズ
-- 【常】：このシグニのパワーはあなたのライフクロス１枚につき－2000される。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《エルドラ×マークⅢ　BURST》がいる場合、対戦相手のシグニ１体を対象とし、手札から＜水獣＞のシグニを好きな枚数捨てる。ターン終了時まで、それのパワーをこの方法で捨てたカード１枚につき－8000する。
-- 【出】ライフクロス１枚をクラッシュする：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetValue(function(e) return -2000*Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_LIFE,0,nil):GetCount() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3520) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local d=Duel.SelectDiscard(tp,0,99,aux.ClassFilter(0,RACE_SUIJU))
    local n=d:GetCount()
    if n>0 then Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD) end
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,-8000*n) end
  end)
  c:RegisterEffect(e2)
  -- 크러시한 카드의 라이프 버스트는 뽑은 뒤 발동(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>0 end
    Duel.Crush(tp,1)
  end)
  e3:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e3)
end
