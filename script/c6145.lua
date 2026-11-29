-- WXEX2-32 羅星姫　モノセロス
-- 【常】：あなたのターンの間、あなたの＜宇宙＞のレゾナ１体が対戦相手の効果によって場を離れる場合、代わりにこのシグニを場からトラッシュに置いてもよい。
-- 【出】《白》：このシグニをチアガールにする。
-- 【起】《ダウン》：あなたのデッキから＜宇宙＞のシグニ１枚を探して場に出し、デッキをシャッフルする。ターン終了時、そのシグニを場からトラッシュに置く。
-- ライフバースト：あなたのトラッシュから＜宇宙＞のシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
s.uchu=aux.ClassFilter(0,RACE_UCHU)
-- 「代わりにこのシグニを場からトラッシュに置いてもよい」(내 효과의 대체라 다른 대체는 묻지 않는다)
aux.LEAVE_GUARD_OPS[id]=function(ge,c) Duel.SendToTrash(ge:GetHandler(),REASON_RULE) end
function s.initial_effect(c)
  -- [の間] 【常】 한 번에 하나만(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return s.uchu(x) and x:IsType(TYPE_RESONA) end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(0)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
  -- 그 사이 장을 떠났으면 그대로(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(aux.SelfDownCost)
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,s.uchu,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
    if not (x and x:IsLocation(LOCATION_SZONE)) then return end
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      if x:IsLocation(LOCATION_SZONE) and x:IsEnteredThisTurn() then Duel.SendToTrash(x,REASON_EFFECT) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.uchu,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e9:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
