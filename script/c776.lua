-- WXDi-P03-009 至高へ飛翔　レイ
-- 【チーム】＜No Limit＞
-- 【チーム自】：あなたのアタックフェイズ開始時、このターンにあなたが効果によってカードを２枚以上引いていた場合、レベル２以下のシグニ１体を対象とし、《青》《無》を支払ってもよい。そうした場合、それをデッキの一番下に置く。
-- 【出】：カードを１枚引き【エナチャージ１】をする。
-- 【起】《ゲーム１回》アップ状態のレベル２のルリグ２体をダウンする：手札をすべて捨てる。この方法で捨てた青のカードと同じ枚数、対戦相手は手札を捨てる。
local s,id=GetID()
s.team="No Limit"
function s.initial_effect(c)
  -- 조건을 채우지 않으면 대상도 고르지 않는다. 채우면 대상은 강제(WXDi-P02-043 FAQ 6)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.IsTeam(tp,s.team) and Duel.GetDrawCount(tp)>=2 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{U}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{U}{C}") then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsUp() and x:GetLevel()==2 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_COST)
  end)
  e3:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()==0 then return end
    Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD)
    local n=h:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsColor(COLOR_BLUE) end,nil):GetCount()
    if n>0 then aux.Discard(1-tp,n) end
  end)
  c:RegisterEffect(e3)
end
