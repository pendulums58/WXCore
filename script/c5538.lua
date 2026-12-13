-- WXDi-P10-034 羅植姫　ユキ//メモリア
-- 【自】：あなたのアタックフェイズ開始時、あなたのデッキの上からカードを４枚見る。その中から１枚を裏向きでシグニゾーンに置き、残りを好きな順番でデッキの一番下に置く。次のあなたのメインフェイズ開始時、そのカードを表向きにしてもよい。そうした場合、そのシグニが場にあるかぎり、そのシグニのパワーを＋5000する。そうしなかった場合、そのカードを手札に加える。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다). 시그니가 있는 존에도 둔다(FAQ 2).
  -- 이 시그니가 떠나거나 능력을 잃어도 다음 메인 페이즈 개시 시는 처리한다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    local set=x and Duel.SetLayer(x,LAYER_FACEDOWN,tp)
    local r=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if r:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,r),false) end
    if not set then return end
    local now=Duel.GetTurnCount()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
    e1:SetCountLimit(1)
    e1:SetCondition(function() return Duel.GetTurnPlayer()==tp and Duel.GetTurnCount()>now end)
    e1:SetOperation(function()
      if not x:IsLocation(LOCATION_FACEDOWN) then return end
      if not Duel.SelectYesNo(tp) then Duel.SendToHand(x) return end
      -- 스펠은 시그니 존에 있을 수 없어 트래시(FAQ 1). 시그니가 있는 존이면 룰 처리로 둘 중 하나를 트래시(FAQ 2, 고르는 건 시그니 수 상한처럼 컨트롤러)
      local y=x:IsSigni() and Duel.GetMatchingGroup(function(z) return z:IsSigni() and z:GetZone()==x:GetZone() end,tp,LOCATION_SZONE,0,nil):GetFirst()
      if y then
        local g=Group.CreateGroup()
        g:AddCard(x)
        g:AddCard(y)
        local pick=Duel.SelectCards(tp,g,1,1):GetFirst()
        if pick==y then Duel.SendToTrash(y,REASON_RULE) end
      end
      if not x:IsSigni() or not Duel.OpenLayer(x) then Duel.SendToTrash(x,REASON_RULE) return end
      -- [の間] 그 시그니가 장에 있는 동안
      local e2=Effect.CreateEffect(x)
      e2:SetType(EFFECT_TYPE_SINGLE)
      e2:SetCode(EFFECT_UPDATE_POWER)
      e2:SetValue(5000)
      x:RegisterEffect(e2)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END,3)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
