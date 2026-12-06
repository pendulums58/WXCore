-- WXDi-P14-007 アロス・ピルルク　kl
-- 【自】《ターン１回》：あなたのターンの間、コストか効果によってあなたが手札を１枚捨てたとき、カードを１枚引く。
-- 【起】《ターン１回》手札を３枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
-- 【起】エクシード４：フェゾーネマジックのクラフトから２種類を１枚ずつ公開しルリグデッキに加える。（フェゾーネマジックは５種類ある）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return Duel.GetTurnPlayer()==tp and r&REASON_DISCARD~=0 and r&REASON_GUARD==0
      and eg:Filter(function(x) return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCost(aux.DiscardCost(3))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)

  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_IGNITION)
  e9:SetDescription(aux.Ability(id,2))
  e9:SetRange(LOCATION_LRIG)
  e9:SetExceedCost(4)
  -- 같은 종류 2장은 안 된다(FAQ 1). 공개하고 루리그 덱에
  e9:SetOperation(function(e,tp)
    local m=Duel.SelectModes(tp,2,2,aux.STR.FEZONE_WHITE,aux.STR.FEZONE_RED,aux.STR.FEZONE_BLUE,aux.STR.FEZONE_GREEN,aux.STR.FEZONE_BLACK)
    local g=Group.CreateGroup()
    for _,i in ipairs(m) do
      local x=Duel.AddCraft(({5859,5860,5861,5862,5863})[i+1],tp)
      if x then g:AddCard(x) end
    end
    if g:GetCount()>0 then Duel.ConfirmCards(1-tp,g) end
  end)
  c:RegisterEffect(e9)
end
