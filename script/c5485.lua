-- WXDi-P09-047 幻竜姫　真・遊月//メモリア
-- 【自】：あなたのアタックフェイズ開始時、あなたのライフクロスが１枚以下で対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【自】：このシグニがアタックしたとき、このターンにあなたの効果によって対戦相手のエナゾーンからカードが１枚以上トラッシュに置かれていた場合、《赤》《緑》《無》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()<=1
      and Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()>=2
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 상대가 내 효과로 에나 코스트를 낸 것은 세지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetEnaTrashedByOpp(1-tp)>0 end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not Duel.CanPayEna(tp,"{R}{G}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}{G}{C}") then return end
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
