-- WX26-P1-030 メル＝エンゼルキス
-- 【起】《ターン２回》《緑×0》：あなたの＜調理＞のシグニ１体を対象とし、クラフトの《コードイート　マヨネーズ》か《コードイート　ステーキソース》か《コードイート　チョコスプレー》１枚をそれの【アクセ】にする。
-- 【起】《ゲーム１回》ベルセルク《緑×0》：次の対戦相手のアタックフェイズの間、対戦相手のシグニの【自】能力は発動せず、対戦相手のシグニは可能ならばアタックしなければならない。
local s,id=GetID()
local CRAFTS={4376,4378,4379}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_CHOURI),tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) or not tc:CanAcce() then return end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local cr=Duel.AddCraft(CRAFTS[m+1],tp)
    if cr then Duel.Acce(cr,tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local cond=function(e2) return Duel.GetTurnPlayer()==1-tp and Duel.GetPhase()==PHASE_ATTACK end
    -- [の間] 次の対戦相手のアタックフェイズの間、対戦相手のシグニの【自】能力は発動しない
    local da=Effect.CreateEffect(h)
    da:SetType(EFFECT_TYPE_FIELD)
    da:SetCode(EFFECT_DISABLE_ABILITY)
    da:SetTargetRange(0,LOCATION_SZONE)
    da:SetCondition(cond)
    da:SetTarget(function(e2,x) return x:IsSigni() end)
    da:SetValue(ABILITY_AUTO)
    da:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(da,tp)
    -- [の間] 次の対戦相手のアタックフェイズの間、対戦相手のシグニは可能ならばアタックしなければならない
    local ma=Effect.CreateEffect(h)
    ma:SetType(EFFECT_TYPE_FIELD)
    ma:SetCode(EFFECT_MUST_ATTACK)
    ma:SetTargetRange(0,LOCATION_SZONE)
    ma:SetCondition(cond)
    ma:SetTarget(function(e2,x) return x:IsSigni() end)
    ma:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(ma,tp)
  end)
  c:RegisterEffect(e2)
end
