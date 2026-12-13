-- WXDi-P05-037 大罠　ハーメルン
-- 【自】：このシグニがアタックしたとき、対戦相手は手札を２枚捨ててもよい。そうした場合、このアタックを無効にする。
-- 【自】：あなたのアタックフェイズ開始時、このシグニの正面のシグニ１体を対象とし、《青》《青》を支払ってもよい。そうした場合、それを裏向きにする。このターン終了時、この方法で裏向きにしたシグニを、同じ場所にシグニがない場合、表向きにする。同じ場所にシグニがある場合、トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대가 정한다. 1장 이하면 고를 수 없다(FAQ 1). HAMELN STEP으로 얻은 「無効にされない」면 무효로 하지 않는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(p) or aux.Discard(p,2)<2 then return end
    if not e:GetHandler():HasKeyword(EFFECT_NO_NEGATE) then Duel.NegateAttack() end
  end)
  c:RegisterEffect(e1)
  -- 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다). 붙은 카드는 룰 처리로 치운다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local f=e:GetHandler():GetFrontCard()
    if f then Duel.SelectTarget(tp,function(x) return x==f end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{U}{U}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{U}{U}") then return end
    local z=tc:GetZone()
    if not Duel.SetLayer(tc,LAYER_FACEDOWN,1-tp,z) then return end
    -- 같은 존(FAQ 2)에 시그니가 없으면 앞면으로, 있으면 트래시에
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      if not tc:IsLocation(LOCATION_FACEDOWN) then return end
      if not Duel.OpenLayer(tc) then Duel.SendToTrash(tc,REASON_EFFECT) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
