-- WXEX2-17 精華の清歌　アン・フィフス
-- 【自】《ターン１回》：対戦相手のシグニ１体かセンタールリグ１体がアタックしたとき、そのアタックを無効にする。
-- 【自】：あなたのアタックフェイズ開始時、あなたの＜美巧＞のシグニ１体をバニッシュしてもよい。そうした場合、あなたのデッキからこの方法でバニッシュしたシグニのレベル以下の＜美巧＞のシグニ１枚を探して場に出し、デッキをシャッフルする。
-- 【起】《アタックフェイズアイコン》エクシード１：対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
s.bikou=aux.ClassFilter(0,RACE_BIKOU)
function s.initial_effect(c)
  -- 처음 어택에서 반드시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()~=tp and (x:IsSigni() or x:IsLocation(LOCATION_LRIG))
  end)
  e1:SetOperation(function() Duel.NegateAttack() end)
  c:RegisterEffect(e1)
  -- 치어 존의 시그니도 바니시할 수 있다. 내는 곳은 시그니 존(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(s.bikou,tp,LOCATION_SZONE,0,nil),0,1):GetFirst()
    if not x then return end
    local lv=x:GetLevel()
    if Duel.Banish(x)==0 then return end
    local y=aux.Search(tp,function(w) return s.bikou(w) and w:GetLevel()<=lv end,1):GetFirst()
    if y then Duel.PutOnField(y,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetExceedCost(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
