-- WX26-P1-067 幻怪　メンレイキ
-- 【常】：あなたの＜怪異＞のシグニは「【自】：あなたのターン終了時、次の対戦相手のターン終了時まで、このシグニのパワーを＋2000する。」を得る。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》《コインアイコン》：あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetCode(EVENT_TURN_END)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then do local p=Effect.CreateEffect(e:GetHandler()) p:SetType(EFFECT_TYPE_SINGLE) p:SetCode(EFFECT_UPDATE_POWER) p:SetValue(2000) p:SetReset(RESET_PHASE+PHASE_END,2) h:RegisterEffect(p) end end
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
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(3)
  e2:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,5)
    if top:GetCount()==0 then return end
    Duel.ConfirmCards(tp,top)
    local sg=Duel.SelectCards(tp,top,0,1)
    if sg:GetCount()>0 then Duel.SendToHand(sg,REASON_EFFECT) end
    local rest=top:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
