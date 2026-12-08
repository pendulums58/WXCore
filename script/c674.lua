-- WX26-P1-116 幻水　アペニーパファー
-- 【出】《無》：あなたのデッキの上からカードを３枚見る。その中からあなたの場にいるルリグと共通する色を持つカード１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：対戦相手のルリグ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}")
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,3)
    if top:GetCount()==0 then return end
    Duel.ConfirmCards(tp,top)
    local lg=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    local col=0
    for x in lg:Iter() do col=col|x:GetColor() end
    local cands=top:Filter(function(x) return (x:GetColor()&col)~=0 end,nil)
    if cands:GetCount()>0 then
      local sg=Duel.SelectCards(tp,cands,1,1)
      if sg:GetCount()>0 then
        Duel.RevealCards(sg)
        Duel.SendToHand(sg,REASON_EFFECT)
      end
    end
    local rest=top:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
  end)
  c:RegisterEffect(lb)
end
