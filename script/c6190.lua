-- WXEX2-77 白鳩飼い　サンドリヨン
-- 【常】：あなたのターンの間、このシグニのパワーはあなたのトラッシュにあるカード１０枚につき＋5000される。
-- 【出】《黒》：このシグニをチアガールにする。
-- 【自】：このカードがデッキからトラッシュに置かれたとき、このカードをトラッシュから場に出してもよい。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 10장마다(18장이면 ＋5000. FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(function(e)
    return 5000*(Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()//10)
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{B}")
  -- 리프레시로 덱에 돌아갔으면 나오지 않는다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_TO_TRASH)
  e3:SetCondition(function(e) return e:GetHandler():IsPreviousLocation(LOCATION_MDECK) end)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e3)
end
