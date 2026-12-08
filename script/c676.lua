-- WX26-P1-118 コードアンチ　スイシャ
-- 【出】：あなたのデッキの上からカードを３枚見る。その中からカード１枚をトラッシュに置き、カード１枚をデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,3)
    if top:GetCount()==0 then return end
    Duel.ConfirmCards(tp,top)
    local tr=Duel.SelectCards(tp,top,1,1)
    if tr:GetCount()>0 then Duel.SendToTrash(tr,REASON_EFFECT) end
    local rem=top:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rem:GetCount()>0 then
      local put_top=Duel.SelectCards(tp,rem,1,1):GetFirst()
      if put_top then Duel.SendToDeckPosition(put_top,1) end
      local rest=rem:Filter(function(x) return x~=put_top and x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,3)
    if top:GetCount()==0 then return end
    Duel.ConfirmCards(tp,top)
    local cands=top:Filter(function(x) return x:IsSigni() end,nil)
    if cands:GetCount()>0 then
      local tc=Duel.SelectCards(tp,cands,1,1):GetFirst()
      if tc then
        Duel.RevealCards(tc)
        local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
        if m==0 then Duel.SendToHand(tc,REASON_EFFECT)
        else Duel.PutOnField(tc,tp) end
      end
    end
    local rest=top:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(lb)
end
