-- WX25-CP1-071 乙花スミレ
-- 【自】：このシグニがアタックしたとき、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【絆常】《相手ターン》：このシグニのパワーは＋5000される。
-- （《相手ターン》の能力は、対戦相手のターンの間にのみ有効になる）
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場にあるすべてのシグニが＜ブルアカ＞の場合」: 이 시그니 혼자여도 된다(FAQ 1)
local function all_ba(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 end
local function peek_discard(tp)
  local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil),1,1)
  if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return all_ba(tp) end)
  e1:SetOperation(function(e,tp) peek_discard(tp) end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  eb:SetValue(5000)
  c:RegisterEffect(eb)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(Group.CreateGroup(tc),false) end
  end)
  c:RegisterEffect(e3)
end
