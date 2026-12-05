-- WXDi-P09-007 メル＝チアーズ
-- 【出】：あなたのルリグデッキに《コードイート　ケチャチャ》１枚と《コードイート　セアブラマシマシ》１枚と《コードイート　オンタマ》１枚を加える。
-- 【起】《無》：あなたのシグニ１体を対象とし、あなたのルリグデッキからクラフトであるシグニ１枚をそれの【アクセ】にする。
-- 【起】《ゲーム１回》《緑×0》：次の対戦相手のターンの間、対戦相手はスペルと【起】能力を使用できない。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱 매수에는 세지 않는다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    for _,cid in ipairs{5512,5513,5514} do Duel.AddCraft(cid,tp) end
  end)
  c:RegisterEffect(e1)
  -- 이미 【アクセ】가 붙은 시그니에는 붙일 수 없다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:CanAcce() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e) and tc:CanAcce()) then return end
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_CRAFT) and x:IsSigni() end,tp,LOCATION_LDECK,0,nil)
    local ac=Duel.SelectCards(tp,g,1,1):GetFirst()
    if ac then Duel.Acce(ac,tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    -- [の間] 次の対戦相手のターンの間
    local now=Duel.GetTurnCount()
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    local con=function() return Duel.GetTurnPlayer()~=tp and Duel.GetTurnCount()>now end
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_USE)
    e1:SetTargetRange(0,1)
    e1:SetTarget(function(e2,x) return x:IsType(TYPE_SPELL) end)
    e1:SetCondition(con)
    e1:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e1,tp)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_DISABLE_ABILITY)
    e2:SetTargetRange(0,LOCATION_FIELD+LOCATION_HAND+LOCATION_TRASH+LOCATION_ENA)
    e2:SetValue(ABILITY_IGNITION)
    e2:SetCondition(con)
    e2:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e3)
end
