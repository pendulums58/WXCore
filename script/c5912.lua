-- WXDi-P15-050 幻水姫　フクロウナギ//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《解放者エルドラ×マークν》がいる場合、以下の２つから１つを選ぶ。
-- ①対戦相手は手札を１枚捨てる。
-- ②あなたの場にあるシグニの下にカードが合計２枚以上ある場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【出】手札から＜解放派＞のシグニ１枚をこのシグニの下に置く：カードを１枚引く。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
function s.unders(tp)
  local n,k=0,0
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
    local u=x:GetUnderGroup():GetCount()
    n=n+u
    if u>0 then k=k+1 end
  end
  return n,k
end
function s.initial_effect(c)
  -- 2체에 1장씩이어도 합계 2장(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(5872) end,tp,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,0,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then aux.Discard(1-tp,1) return end
    if s.unders(tp)<2 then return end
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(s.kai,tp,LOCATION_HAND,0,nil)
    if chk==0 then return g:GetCount()>0 and e:GetHandler():IsLocation(LOCATION_SZONE) end
    Duel.PutUnder(e:GetHandler(),Duel.SelectCards(tp,g,1,1))
  end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
