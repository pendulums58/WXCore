-- WXDi-P16-064 コードアンチ　イオナ//THE DOOR
-- 【自】：あなたのターン終了時、対戦相手のエナゾーンにカードが２枚以上ある場合、あなたのシグニの下から＜解放派＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【常】：このカードの上にある＜解放派＞のシグニは「【自】：あなたのアタックフェイズ開始時、《赤》《無》《無》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。」を得る。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
function s.under_trash(tp)
  local g=Group.CreateGroup()
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do g:Merge(x:GetUnderGroup():Filter(s.kai,nil)) end
  if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()>=2 end)
  e1:SetOperation(function(e,tp)
    if not s.under_trash(tp) then return end
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not Duel.CanPayEna(tp,"{R}{C}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}{C}{C}") then return end
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  -- [の間] 【常】 이 카드가 ＜解放派＞ 시그니의 아래에 있을 때. 2장이면 둘 다 얻는다(FAQ)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and s.kai(x) end)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
end
