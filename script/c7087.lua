-- WXK11-016 繚乱する花束　アルフォウＶＳハイティ
-- 【常】：各プレイヤーのライフクロスは１ターンに２枚までしかクラッシュされない。
-- 【出】：あなたのデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
-- 【起】《メインフェイズアイコン》《アタックフェイズアイコン》このキーを場からルリグトラッシュに置く：対戦相手のルリグトラッシュからアーツ１枚を対象とし、それをあなたのルリグデッキにあるかのように使用してもよい。この方法でそのアーツを使用する際、コストの色を無視して支払える。それがチェックゾーンから別の領域に移動される場合、代わりにゲームから除外される。（限定条件、使用タイミングは無視しない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 양쪽 플레이어. 이 키가 나오기 전에 이 턴에 크러시된 장수도 센다(FAQ 1·2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_CRUSH_LIMIT)
  e1:SetRange(LOCATION_KEY)
  e1:SetTargetRange(1,1)
  e1:SetValue(2)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  -- 덱이 2장 이하면 그만큼 놓고, 리프레시는 처리가 끝난 뒤(FAQ 4)
  e2:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_KEY)
  e3:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return e:GetHandler():IsLocation(LOCATION_KEY) end
    Duel.SendToLrigTrash(e:GetHandler(),REASON_COST)
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_ARTS) end,tp,0,LOCATION_LTRASH,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- 지금 그 아츠의 사용 타이밍이고 내 한정 조건에 맞아야 한다(괄호)
    local now=Duel.GetPhase()==PHASE_ATTACK and TIMING_ATTACK or TIMING_MAIN
    if not (tc:HasTiming(now) and tc:IsLimitOk(tp) and Duel.SelectYesNo(tp)) then return end
    -- [の間] 이 사용 동안만 루리그 덱에 있는 것처럼, 코스트의 색은 무시(《無》로 낸다)
    local using=true
    local u=Effect.CreateEffect(e:GetHandler())
    u:SetType(EFFECT_TYPE_SINGLE)
    u:SetCode(EFFECT_USE_AS_LDECK)
    u:SetCondition(function() return using end)
    u:SetValue(tp)
    u:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(u)
    -- [の間] 「それがチェックゾーンから別の領域に移動される場合、代わりにゲームから除外される」
    local ex=Effect.CreateEffect(e:GetHandler())
    ex:SetType(EFFECT_TYPE_FIELD)
    ex:SetCode(EFFECT_MOVE_REDIRECT)
    ex:SetTargetRange(1,1)
    ex:SetValue(function(e2,y,from) if y==tc and from==LOCATION_CHECK then return LOCATION_EXCLUDE end end)
    ex:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(ex,tp)
    Duel.UseFree(tc,tp,true)
    using=false
  end)
  c:RegisterEffect(e3)
end
