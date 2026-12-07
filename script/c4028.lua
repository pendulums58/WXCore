-- WX25-P2-063 コードハート　Cメラ
-- 【自】《相手ターン》《ターン１回》：グロウフェイズ以外で対戦相手の効果によってカードが１枚以上対戦相手の手札に移動したとき、対戦相手は手札を１枚捨てる。
-- 【起】《ターン１回》《青》《黒》：あなたの場に《コード・ピルルク・APEX2》がいる場合、対戦相手のシグニ１体を対象とし、あなたのトラッシュからそれぞれレベルの異なる＜電機＞のシグニ３枚を好きな順番でデッキの一番下に置く。そうした場合、それをバニッシュする。
local s,id=GetID()
local denki=aux.ClassFilter(0,RACE_DENKI)
function s.initial_effect(c)
  -- 드로·덱 위 보기·트래시·에나에서 패로 모두. 드로 페이즈의 드로는 효과가 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_HAND)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return Duel.GetTurnPlayer()~=tp and Duel.GetPhase()~=PHASE_GROW and r&REASON_EFFECT~=0 and rp==1-tp
      and eg:Filter(function(x) return x:GetControler()==1-tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{U}{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(function(x) return x:IsCardName(4000) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(denki,tp,LOCATION_TRASH,0,nil)
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==0 or (sg:GetCount()==3 and aux.DistinctLevels(sg)) end)
    local sg=Duel.SelectCards(tp,g,0,3)
    if sg:GetCount()~=3 then return end
    Duel.SendToDeckBottom(Duel.SelectOrder(tp,sg),false)
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e2)
end
