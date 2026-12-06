-- WXK11-012 サポーター　明治＆有栖＆江良
-- あなたのセンタールリグが＜にじさんじ＞の場合、このキーを場に出すためのコストは《コイン×0》になる。
-- 【常】：あなたは対戦相手のレベル２以下のルリグによってダメージを受けない。
-- 【自】：あなたのセンタールリグがグロウしたとき、【エナチャージ１】をする。
-- 【起】このキーを場からルリグトラッシュに置く：対象の対戦相手のシグニ１体を手札に戻す。あなたのトラッシュから対象のシグニ１枚を手札に加える。あなたのデッキからシグニ１枚を探して場に出し、デッキをシャッフルする。
-- （PR-K084 c401과 같은 능력. 상대 시그니가 없어도 쓸 수 있다, FAQ 1）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 센터 루리그가 ＜にじさんじ＞면 키를 낼 코스트가 《コインアイコン×0》
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetCode(EFFECT_COIN_COST_ZERO)
  e0:SetRange(LOCATION_LDECK)
  e0:SetCondition(function(e)
    local lc=Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_LRIG,0,nil):GetFirst()
    return lc and lc:IsLrigType(LRIG_NIJISANJI)
  end)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  -- [の間] 【常】 레벨 2 이하인 상대 루리그로
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_NO_DAMAGE)
  e1:SetValue(aux.DAMAGE.OPP_LRIG_ATTACK)
  e1:SetRange(LOCATION_KEY)
  e1:SetTargetRange(1,0)
  e1:SetCondition(function(e) local tp=e:GetHandlerPlayer() local oc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst() return oc and oc:GetLevel()<=2 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_GROW)
  e2:SetRange(LOCATION_KEY)
  e2:SetCondition(function(e,tp,eg,ep) return ep==tp and eg:GetFirst():IsLocation(LOCATION_LRIG) end)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_KEY)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return e:GetHandler():IsLocation(LOCATION_KEY) end
    Duel.SendToLrigTrash(e:GetHandler(),REASON_COST)
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    end
    local x=aux.Search(tp,Card.IsSigni,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
end
