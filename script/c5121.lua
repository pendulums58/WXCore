-- WXDi-P04-006 DEVIL’S CARNIVAL (ピース)
-- （ピースはあなたの場にルリグが３体いると使用できる）
-- あなたの＜悪魔＞のシグニ２体を場からトラッシュに置く。そうした場合、このゲームの間、あなたは以下の能力を得る。
-- 『【自】：あなたのターン終了時、あなたのトラッシュから＜悪魔＞のシグニ１枚を対象とし、それを手札に加える。』
local s,id=GetID()
s.akuma=aux.ClassFilter(0,RACE_AKUMA)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 장의 시그니만(라이즈 밑의 카드는 아니다, FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(s.akuma,tp,LOCATION_SZONE,0,nil)
    if g:GetCount()<2 then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)<2 then return end
    -- [の間] 「このゲームの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EVENT_TURN_END)
    e1:SetCondition(function() return Duel.GetTurnPlayer()==tp end)
    e1:SetOperation(function()
      local tc=Duel.SelectTarget(tp,s.akuma,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
