-- WXDi-P10-008 参上　緑姫
-- 【出】：あなたの手札からカードを３枚までエナゾーンに置く。
-- 【起】《ターン１回》《緑×0》：シグニ１体を対象とし、ターン終了時まで、それのパワーを＋5000する。
-- 【起】《ゲーム１回》《緑》《緑》《緑》《無》：あなたのエナゾーンからすべてのカードをトラッシュに置く。この効果であなたのトラッシュに置いたカード１枚につき対戦相手は自分のエナゾーンからカードを１枚選びトラッシュに置く。対戦相手のすべてのシグニをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),0,3)
    if g:GetCount()>0 then Duel.SendToEna(g) end
  end)
  c:RegisterEffect(e1)
  -- 상대 시그니도 된다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  -- 코스트로 낸 에나는 세지 않는다(FAQ 2). 상대 에나가 없어도 내 에나는 모두 트래시(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetEnaCost("{G}{G}{G}{C}")
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
    local n=g:GetCount()>0 and Duel.SendToTrash(g,REASON_EFFECT) or 0
    local o=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    n=math.min(n,o:GetCount())
    if n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,o,n,n),REASON_EFFECT) end
    local sg=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if sg:GetCount()>0 then Duel.SendToTrash(sg,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
