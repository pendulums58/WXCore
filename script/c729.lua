-- WXDi-P08-051 幻水　アキノ//メモリア
-- 【常】：このシグニは覚醒状態であるかぎり、「【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを２枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。」を得る。
-- 【出】：対戦相手の手札が６枚以上ある場合、このシグニは覚醒する。（シグニは覚醒すると場にあるかぎり覚醒状態になる）
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e,tp) s.LookTake(tp,2,nil,0,1) end)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():IsAwakened() end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 패가 줄어도 覚醒은 그대로(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=6 end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Awaken(h) end
  end)
  c:RegisterEffect(e2)
end
-- 「デッキの上からカードをｎ枚見る。その中から…を（ｍ枚まで）手札に加え、残りを好きな順番でデッキの一番下に置く」. min은 고를 수 있으면 반드시
function s.LookTake(tp,n,filter,min,max)
  local g=Duel.GetDecktopGroup(tp,n)
  local k=math.min(min,g:Filter(filter or function() return true end,nil):GetCount())
  local got,rest=aux.ExcavateToHand(tp,n,filter,k,max,true)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  return got
end
