-- WXDi-P05-015 掲げし者　タウィル＝トレ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に赤のシグニが３体以上ある場合、【エナチャージ１】をする。
-- 【起】《ゲーム１回》《赤×0》：あなたのデッキの上からカードを６枚見て、その中からカード３枚を表向きの束にし、残りを裏向きの束にする。対戦相手はどちらかの束をトラッシュに置き、あなたは残りの束を手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):GetCount()>=3 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 3장 이하면 모두 앞면 묶음, 뒷면 묶음은 0장(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,6)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local k=math.min(3,g:GetCount())
    local up=Duel.SelectCards(tp,g,k,k)
    local down=g:Filter(function(x) return not up:IsContains(x) end,nil)
    Duel.RevealCards(up)
    local pick=Duel.SelectOption(1-tp,aux.Stringid(id,0),aux.Stringid(id,1))
    local trash,hand=up,down
    if pick==1 then trash,hand=down,up end
    if trash:GetCount()>0 then Duel.SendToTrash(trash,REASON_EFFECT) end
    if hand:GetCount()>0 then Duel.SendToHand(hand) end
  end)
  c:RegisterEffect(e2)
end
