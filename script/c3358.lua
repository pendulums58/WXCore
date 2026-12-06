-- WX24-P1-015 挟界の閻魔　ウリス
-- 【自】《ターン１回》：あなたのメインフェイズの間、あなたのレベル２以下の＜悪魔＞のシグニ１体がコストか効果によって場からトラッシュに置かれたとき、あなたのトラッシュからそのシグニより高いレベルを持つ＜悪魔＞のシグニを１枚まで対象とし、それを場に出す。
-- 【起】《ゲーム１回》デザイア　シグニ１体を場からトラッシュに置く：あなたのトラッシュから【ライフバースト】を持たないカード１枚を対象とし、それをライフクロスに加える。
local s,id=GetID()
local function fit(tp)
  return function(x)
    return x:IsSigni() and x:IsClass(0,RACE_AKUMA) and x:GetLevel()<=2 and x:IsPreviousLocation(LOCATION_SIGNI) and x:GetPreviousControler()==tp
  end
end
function s.initial_effect(c)
  -- 같이 놓였으면 그중 하나를 고른다(FAQ 2). 【起】의 코스트로 놓여도 트리거(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    if Duel.GetTurnPlayer()~=tp or Duel.GetPhase()~=PHASE_MAIN then return false end
    return r&(REASON_EFFECT|REASON_COST)~=0 and r&REASON_BANISH==0 and eg:Filter(fit(tp),nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=eg:Filter(fit(tp),nil)
    local x=g:GetCount()>1 and Duel.SelectCards(tp,g,1,1):GetFirst() or g:GetFirst()
    local lv=x and x:GetLevel() or 99
    Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsClass(0,RACE_AKUMA) and y:GetLevel()>lv end,tp,LOCATION_TRASH,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return not x:IsLifeBurst() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToLife(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
