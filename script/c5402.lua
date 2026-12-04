-- WXDi-P07-091 凶将　アグラヴェイン
-- 【ライズ】あなたの＜武勇＞のシグニ１体の上に置く（この条件を満たさなければ場に出せない）
-- 【出】《黒》：以下の２つから１つを選ぶ。
-- ①対戦相手のレベル１のシグニ１体を対象とし、それをバニッシュする。
-- ②あなたのトラッシュから＜武勇＞のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,aux.ClassFilter(0,RACE_BUYU),1)
  -- 코스트로 트래시에 둔 카드도 ②의 대상(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SZONE,1,1,nil)
    else Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_BUYU),tp,LOCATION_TRASH,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then Duel.Banish(tc) else Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
