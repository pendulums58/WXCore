-- WXDi-CP02-077 花岡ユズ
-- 【自】《ターン２回》：あなたのターンの間、コストか効果１つによって、あなたが手札から＜ブルアカ＞のカードを１枚以上捨てたとき、《無》を支払ってもよい。そうした場合、カードを１枚引く。
-- 【絆自】：あなたのアタックフェイズ開始時、手札を１枚捨ててもよい。そうした場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(2)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    if Duel.GetTurnPlayer()~=tp or r&REASON_DISCARD==0 or r&(REASON_COST+REASON_EFFECT)==0 then return false end
    if not Duel.CanPayEna(tp,"{C}") then return false end
    return eg:Filter(function(x) return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) and ba(x) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.PayEna(tp,"{C}") then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=1 end))
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<1 then return end
    aux.Discard(tp,1)
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sc=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() end,nil),0,1):GetFirst()
    if sc then
      Duel.RevealCards(sc)
      if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(sc)
      else Duel.PutOnField(sc,tp) end
    end
    local rest=g:Filter(function(x) return x~=sc end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(lb)
end
