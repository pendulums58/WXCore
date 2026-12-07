-- WX25-CP1-020 勘解由小路ユカリ[まっすぐに芽生えた決意]
-- 【自】：あなたのアタックフェイズ開始時、【エナチャージ１】をする。あなたのエナゾーンにカードがない場合、代わりに【エナチャージ２】をする。
-- 【起】《ゲーム１回》エナゾーンからすべてのカードをトラッシュに置く：この方法でカードを３枚以上トラッシュに置いた場合、対戦相手のライフクロス１枚をエナゾーンに置く。７枚以上トラッシュに置いた場合、追加で対戦相手のライフクロス１枚をエナゾーンに置く。
-- 【絆起】《ゲーム１回》《緑×0》：【エナチャージ２】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()==0 and 2 or 1)
  end)
  c:RegisterEffect(e1)
  -- 크러시가 아니라 라이프 버스트는 발동하지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
    e:SetLabel(g:GetCount()>0 and Duel.SendToTrash(g,REASON_COST) or 0)
  end)
  e2:SetOperation(function(e,tp)
    local n=e:GetLabel()
    for i=1,(n>=7 and 2 or n>=3 and 1 or 0) do
      local top=Duel.GetLifetopGroup(1-tp,1)
      if top:GetCount()==0 then break end
      Duel.SendToEna(top)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCondition(aux.BondCon())
  e3:SetOperation(aux.EnaChargeOp(2))
  c:RegisterEffect(e3)
end
