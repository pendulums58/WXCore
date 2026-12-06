-- WXDi-P15-051 羅輝石　花代//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを下にカードがあるあなたのシグニ１体につき－1000する。
-- 【出】手札から＜解放派＞のシグニ１枚をこのシグニの下に置く：カードを１枚引く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
function s.unders(tp)
  local n,k=0,0
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
    local u=x:GetUnderGroup():GetCount()
    n=n+u
    if u>0 then k=k+1 end
  end
  return n,k
end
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
    local _,k=s.unders(tp)
    if tc and tc:IsRelateToEffect(e) and k>0 then aux.AddPower(e,tc,-1000*k) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(s.kai,tp,LOCATION_HAND,0,nil)
    if chk==0 then return g:GetCount()>0 and e:GetHandler():IsLocation(LOCATION_SZONE) end
    Duel.PutUnder(e:GetHandler(),Duel.SelectCards(tp,g,1,1))
  end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    local g=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
    if g:GetCount()>0 then Duel.Down(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
