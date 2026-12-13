-- WXDi-P01-040 翠将姫　ロビンフッド
-- 【常】：あなたの場に他にシグニがないかぎり、このシグニは「【自】：このシグニがアタックしたとき、《緑》《無》を支払ってもよい。そうした場合、対戦相手のすべてのシグニをエナゾーンに置く。」を得る。
-- 【自】：あなたのアタックフェイズ開始時、あなたのシグニを２体まで対象とし、それらを裏向きにしてもよい。このターン終了時、この方法で裏向きにしたシグニを、同じ場所にシグニがない場合、表向きにする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 다른 시그니가 없는 동안 얻는 【自】. 「バニッシュされない」로 막지 못하고 「バニッシュされたとき」도 아니다(FAQ 1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e,tp)
    if not Duel.CanPayEna(tp,"{G}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}{C}") then return end
    local og=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if og:GetCount()>0 then Duel.SendToEna(og) end
  end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetLabelObject(g)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(Card.IsSigni,e:GetHandlerPlayer(),LOCATION_SZONE,0,e:GetHandler()):GetCount()==0 end)
  c:RegisterEffect(e1)
  -- 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다)(FAQ 2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local list={}
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then list[#list+1]=x end
    end
    if #list==0 or not Duel.SelectYesNo(tp) then return end
    local down={}
    for _,x in ipairs(list) do
      if Duel.SetLayer(x,LAYER_FACEDOWN,tp,x:GetZone()) then down[#down+1]=x end
    end
    if #down==0 then return end
    -- 이 시그니가 떠나도 턴 종료 시에 앞면으로. 그때 못 하면 계속 뒷면(FAQ 4·5)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      for _,x in ipairs(down) do
        if x:IsLocation(LOCATION_FACEDOWN) then Duel.OpenLayer(x) end
      end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
