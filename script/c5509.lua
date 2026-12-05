-- WXDi-P09-079 コードオールド　ヴォイニ
-- 【自】《ターン１回》：あなたのメインフェイズの間、あなたのデッキからレベル１のシグニ１枚がトラッシュに置かれたとき、そのシグニを場に出す。ターン終了時、そのシグニを場からトラッシュに置く。
-- 【出】《コインアイコン》：あなたのデッキの上からカードを３枚トラッシュに置く。
local s,id=GetID()
s.lv1=function(x,tp) return x:GetOwner()==tp and x:IsSigni() and x:IsLevelBetween(1,1) and x:IsPreviousLocation(LOCATION_MDECK) and x:IsLocation(LOCATION_TRASH) end
function s.initial_effect(c)
  -- 한꺼번에 여러 장이면 그중 1장을 고른다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN and eg:Filter(s.lv1,nil,tp):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=Duel.SelectCards(tp,eg:Filter(s.lv1,nil,tp),1,1):GetFirst()
    if not (x and Duel.PutOnField(x,tp)) then return end
    local fid=x:GetFieldID()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      if x:IsLocation(LOCATION_SZONE) and x:GetFieldID()==fid then Duel.SendToTrash(x,REASON_EFFECT) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
