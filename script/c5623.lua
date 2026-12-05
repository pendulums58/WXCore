-- WXDi-P11-077 コードライド　マキナ//メモリア
-- 【自】：あなたのアタックフェイズ開始時、このシグニの下からカードを好きな枚数トラッシュに置く。この方法でトラッシュに置いたカード１枚につき対戦相手のデッキの上からカードを１枚トラッシュに置く。
-- 【出】：あなたのデッキの一番上のカードをこのシグニの下に置く。
-- （シグニの下に置かれるカードは表向きである）
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():GetUnderGroup():GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local u=e:GetHandler():GetUnderGroup()
    if u:GetCount()==0 then return end
    local n=Duel.SendToTrash(Duel.SelectCards(tp,u,0,u:GetCount()),REASON_EFFECT)
    local g=Duel.GetDecktopGroup(1-tp,n)
    if n>0 and g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,top) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
end
