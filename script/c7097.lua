-- WXK11-026 不可思議な誇超　コンテンポラ
-- 【常】：あなたのターンの間、対戦相手のトラッシュにあるカードは色とクラスを失う。
-- 【常】：対戦相手の効果はバニッシュ以外でこのシグニを場から移動させない。
-- 【自】：このカードが効果によって手札かデッキからトラッシュに置かれたとき、あなたのターンの場合、このカードをトラッシュから場に出してもよい。
-- ライフバースト：あなたのデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュから対戦相手の選んだカード１枚をライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_CHANGE_COLOR)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_TRASH)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(0)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetCode(EFFECT_SET_CLASS)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(0,LOCATION_TRASH)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
  -- [の間] 【常】 바니시가 아닌 이동(패·덱·에나·트래시·제외)만 막는다. 파워 마이너스는 막지 못한다(FAQ 1)
  local e3=aux.NoMoveByOpp(c,aux.Ability(id,1),LOCATION_SZONE,0,function(x) return x==c end,nil,
    function(e,x,to,reason) return reason&REASON_BANISH==0 end)
  e3:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e3)
  -- 리프레시로 덱에 돌아가면 나오지 않는다(FAQ 2)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e4:SetDescription(aux.Ability(id,2))
  e4:SetCode(EVENT_TO_TRASH)
  e4:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_EFFECT~=0 and e:GetHandler():IsPreviousLocation(LOCATION_HAND+LOCATION_MDECK) and Duel.GetTurnPlayer()==tp end)
  e4:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e4)
  local e5=Effect.CreateEffect(c)
  e5:SetType(EFFECT_TYPE_LIFEBURST)
  e5:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
    if g:GetCount()>0 then Duel.SendToLife(Duel.SelectCards(1-tp,g,1,1)) end
  end)
  c:RegisterEffect(e5)
end
