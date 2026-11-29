-- WXDi-P11-010A 夢限　-Q-
-- 【自】：あなたのグロウフェイズ開始時、このゲームの間、あなたの場にいる《夢限　-Q-》のリミットを＋１する。その後、このルリグのリミットが９以上の場合、あなたの手札とエナゾーンとトラッシュにあるすべてのカードをデッキに加えてシャッフルし、このルリグ以外の、あなたのルリグデッキと場にあるすべてのカードをゲームから除外し、このルリグを裏向きにする。
-- 【出】：あなたのトラッシュから無色のシグニ１枚と無色ではないシグニ１枚を対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_GROW)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このゲームの間、あなたの場にいる《夢限　-Q-》」: 쌓인다
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_UPDATE_LIMIT)
    e1:SetTargetRange(LOCATION_LRIG+LOCATION_ASSIST,0)
    e1:SetTarget(function(e,x) return x:GetCode()==id end)
    e1:SetValue(1)
    Duel.RegisterEffect(e1,tp)
    -- 어시스트 루리그로 늘어난 리미트도 센다(FAQ 1)
    if not h:IsLocation(LOCATION_LRIG) or h:GetLimit()<9 then return end
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND+LOCATION_ENA+LOCATION_TRASH,0,nil))
    -- 이 루리그 말고 루리그 덱·장(시그니·어시스트·키·이 루리그 아래)의 카드를 모두 제외(FAQ 2)
    local g=Duel.GetMatchingGroup(function(x) return x~=h end,tp,LOCATION_LDECK+LOCATION_FIELD,0,nil)
    g:Merge(h:GetUnderGroup())
    if g:GetCount()>0 then Duel.Exclude(g) end
    -- 「このルリグを裏向きにする」: 뒷면 《夢限　-A-》
    Duel.Flip(h,5582)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()==0 end,tp,LOCATION_TRASH,0,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()~=0 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e2)
end
