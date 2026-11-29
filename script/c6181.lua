-- WXEX2-68 幻竜　アルゼンチノ
-- 【自】：このカードがあなたの＜龍獣＞のシグニの効果によって手札から公開されたとき、あなたの＜龍獣＞のシグニ１体を対象とし、ターン終了時まで、それのパワーを＋3000する。その後、あなたの＜龍獣＞のシグニ１体を対象とし、手札から《幻竜　アルゼンチノ》を１枚捨ててもよい。そうした場合、ターン終了時まで、それは【Ｓランサー】を得る。（【Ｓランサー】を持つシグニがバトルでシグニをバニッシュしたとき、対戦相手のライフクロスがある場合はそれを１枚クラッシュする。無い場合は対戦相手にダメージを与える）
local s,id=GetID()
s.ryuju=aux.ClassFilter(0,RACE_RYUJU)
function s.initial_effect(c)
  -- 둘은 같은 시그니여도 다른 시그니여도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_REVEALED_FROM_HAND)
  e1:SetRange(LOCATION_HAND)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local rc=re and re:GetHandler()
    return rp==tp and rc and s.ryuju(rc)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.ryuju,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,3000) end
    local t2=Duel.SelectTarget(tp,s.ryuju,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if not t2 then return end
    local d=Duel.SelectDiscard(tp,0,1,function(x) return x:IsCardName(id) end)
    if d:GetCount()>0 and Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD)>0 then aux.GrantKeyword(e,t2,EFFECT_S_LANCER) end
  end)
  c:RegisterEffect(e1)
end
