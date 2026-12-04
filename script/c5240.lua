-- WXDi-P05-063 羅原　ＣＺ
-- 【自】：このシグニがアタックしたとき、対戦相手はカードを１枚引き、あなたは対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【出】《青》：あなたの場に《羅原姫　ＺｒＯ２》がある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－4000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    Duel.Draw(1-tp,1)
    s.Blind(tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{U}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsCardName(5010) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-4000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
-- 「対戦相手の手札をＮ枚見ないで選び、捨てさせる」: 버린 묶음
function s.Blind(tp,n)
  local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
  local k=math.min(n,h:GetCount())
  if k==0 then return Group.CreateGroup() end
  local g=Duel.SelectCards(tp,h,k,k)
  Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
  return g
end
