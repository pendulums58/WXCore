-- WXDi-CP02-082 生塩ノア
-- 【自】《ターン１回》：あなたのターンの間、コストか効果によってあなたが手札から＜ブルアカ＞のカードを１枚捨てたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。
-- 【絆自】《ターン１回》：対戦相手のターンの間、あなたが手札から＜ブルアカ＞のカードを１枚捨てたとき、カードを１枚引く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    if Duel.GetTurnPlayer()~=tp or r&REASON_DISCARD==0 or r&(REASON_COST+REASON_EFFECT)==0 then return false end
    return eg:Filter(function(x) return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) and ba(x) end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-3000) end -- [まで]
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(aux.BondCon(function(e,tp,eg,ep,ev,re,r)
    if Duel.GetTurnPlayer()==tp or r&REASON_DISCARD==0 then return false end
    return eg:Filter(function(x) return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) and ba(x) end,nil):GetCount()>0
  end))
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,nil)
      if g:GetCount()>0 then Duel.Down(Duel.SelectCards(tp,g,0,math.min(2,g:GetCount()))) end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
