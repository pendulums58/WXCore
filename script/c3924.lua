-- WX25-P1-067 聖天　ベトール
-- 【出】手札から＜天使＞のシグニを１枚捨てる：あなたのトラッシュに＜天使＞のシグニが５枚以上ある場合、対戦相手のレベル１のシグニ１体を対象とし、それを手札に戻す。（コストを支払った後で＜天使＞の枚数を数える）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(1,aux.ClassFilter(0,RACE_TENSHI)))
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_TRASH,0,nil):GetCount()<5 then return end
    -- 코스트를 낸 뒤 센다(FAQ 1)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
