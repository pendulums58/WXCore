-- WXDi-P09-048 コードハート　ピルルクAPEX//メモリア
-- 【常】：【シャドウ（スペル）】
-- 【自】《ターン１回》：あなたがスペルを使用したとき、対戦相手のシグニ１体を対象とし、《青》か《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－8000する。
-- 【出】：あなたのデッキの上からカードを３枚見る。その中からスペル１枚を公開し手札に加え、残りをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 스펠의 라이프 버스트도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x) return x and x:IsType(TYPE_SPELL) end)
  c:RegisterEffect(e1)
  -- 스펠의 라이프 버스트는 사용이 아니다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_USE_CARD)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) local x=eg:GetFirst() return ep==tp and x and x:IsType(TYPE_SPELL) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local u,b=Duel.CanPayEna(tp,"{U}"),Duel.CanPayEna(tp,"{B}")
    if not (u or b) or not Duel.SelectYesNo(tp) then return end
    local cost=u and "{U}" or "{B}"
    if u and b and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==1 then cost="{B}" end
    if not Duel.PayEna(tp,cost) then return end
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,3,function(x) return x:IsType(TYPE_SPELL) end,0,1,true)
    if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
