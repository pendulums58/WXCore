-- WXDi-P09-050 コードアート　Gラボ
-- 【出】：あなたのデッキの上からカードを２枚見る。その中からカード１枚をデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
-- 【自】：あなたのターン終了時、このシグニがアップ状態の場合、あなたのデッキの一番上を公開してもよい。そのカードがスペルの場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 1장은 반드시 덱 위에(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    local r=g:Filter(function(y) return y~=x end,nil)
    if r:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,r),false) end
    if x then Duel.SendToDeckPosition(x,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():IsUp() end)
  e2:SetOperation(function(e,tp)
    if Duel.GetDecktopGroup(tp,1):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsType(TYPE_SPELL) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
end
