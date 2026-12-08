-- WX26-P1-071 幻怪　ロクロクビ
-- 【常】：あなたの＜怪異＞のシグニは「【自】：あなたのメインフェイズ以外でこのシグニが場を離れたとき、あなたのエナゾーンから＜怪異＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、あなたのデッキの上からカードを３枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。」を得る。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetCode(EVENT_LEAVE_FIELD)
  g:SetCondition(function(e,tp)
    return not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN)
  end)
  g:SetOperation(function(e,tp)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_KAII) end,tp,LOCATION_ENA,0,nil)
    if eg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local sg=Duel.SelectCards(tp,eg,1,1)
      if sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_EFFECT) then
        local top=Duel.GetDecktopGroup(tp,3)
        if top:GetCount()==0 then return end
        Duel.ConfirmCards(tp,top)
        local pick=Duel.SelectCards(tp,top,0,1)
        if pick:GetCount()>0 then Duel.SendToHand(pick,REASON_EFFECT) end
        local rest=top:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
        if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
      end
    end
  end)
  -- [の間] あなたの＜怪異＞のシグニは【自】を得る
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsClass(0, RACE_KAII) end)
  e1:SetLabelObject(g)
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
