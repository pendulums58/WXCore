-- WXDi-P01-010 アキノ＊ダブルピース
-- 【出】：対戦相手のレベル１のシグニ１体を対象とし、それを手札に戻す。
-- 【出】《無》《無》手札を１枚捨てる：対戦相手のレベル２のシグニ１体を対象とし、それを手札に戻す。
-- 【出】《無》《無》手札を２枚捨てる：対戦相手のレベル３のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- 맨 위만 강제, 나머지는 코스트를 내지 않고 발동하지 않아도 된다(FAQ 1)
  for lv=1,3 do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,lv-1))
    e1:SetCode(EVENT_ON_PLAY)
    if lv>1 then
      e1:SetEnaCost("{C}{C}")
      e1:SetCost(aux.DiscardCost(lv-1))
    end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    end)
    c:RegisterEffect(e1)
  end
end
