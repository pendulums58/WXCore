-- WXDi-P04-022 デウスリカバリ
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから赤と黒のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
-- 【自】：このカードがエクシードのコストとしてルリグトラッシュに置かれたとき、あなたのトラッシュから赤か黒のシグニ１枚を対象とし、手札を１枚捨ててもよい。そうした場合、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 트래시에 둔 뒤에 대상을 고른다. 한쪽 색만 있어도 된다(FAQ 2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local d=Duel.GetDecktopGroup(tp,2)
    if d:GetCount()>0 then Duel.SendToTrash(d,REASON_EFFECT) end
    Duel.SetSelectCheck(s.pair)
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsColor(COLOR_RED) or x:IsColor(COLOR_BLACK)) end,tp,LOCATION_TRASH,0,0,2,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_LTRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_EXCEED~=0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsColor(COLOR_RED) or x:IsColor(COLOR_BLACK)) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)>0 and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
-- 「赤と黒のシグニをそれぞれ１枚まで」: 2장이면 한 장은 적, 한 장은 흑으로 나눌 수 있어야 한다
function s.pair(g)
  if g:GetCount()<2 then return true end
  local a=g:GetFirst()
  local b=g:Filter(function(x) return x~=a end,nil):GetFirst()
  return (a:IsColor(COLOR_RED) and b:IsColor(COLOR_BLACK)) or (a:IsColor(COLOR_BLACK) and b:IsColor(COLOR_RED))
end
