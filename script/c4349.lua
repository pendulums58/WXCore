-- WX26-P1-089 小罠　コンルス
-- 【自】：あなたのターン終了時、以下の２つから１つを選ぶ。①あなたの手札からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置する。②このシグニと同じシグニゾーンに【マジックボックス】がある場合、カードを１枚引く。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)))
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
      if hg:GetCount()>0 then
        local pick=Duel.SelectCards(tp,hg,0,1):GetFirst()
        if pick then Duel.SetMagicBox(pick,tp) end
      end
    else
      local h=e:GetHandler()
      if h:IsLocation(LOCATION_SZONE) and Duel.GetMagicBox(h:GetZone()) then Duel.Draw(tp,1) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
