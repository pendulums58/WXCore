-- WX24-P1-044 コードハート　Vキューム
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《ロストコード・ピルルク》がいる場合、カードを１枚引くか、対戦相手は手札を１枚捨てる。
-- 【起】《ターン１回》エナゾーンから＜電機＞のシグニを１枚以上トラッシュに置く：あなたの手札からコストの合計が「この方法でトラッシュに置いたカードの枚数＋１」以下のスペル１枚をコストを支払わずに使用する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3356) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.OPP_DISCARD1)==0 then Duel.Draw(tp,1) else aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 늘어난 코스트는 낸다(FAQ 3). 스펠 컷인은 보통대로(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    local sel=Duel.SelectCards(tp,g,1,g:GetCount())
    Duel.SendToTrash(sel,REASON_COST)
    e:SetLabel(sel:GetCount())
  end)
  e2:SetOperation(function(e,tp)
    local n=e:GetLabel()+1
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) and x:GetCostTotal()<=n end,tp,LOCATION_HAND,0,nil)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x then Duel.UseFree(x,tp) end
  end)
  c:RegisterEffect(e2)
end
