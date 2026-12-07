-- WX25-P1-TK6 幻怪　ヤミノザンシ
-- 【常】：このシグニは、正面にアタックしている対戦相手のシグニとバトルしない。（そのシグニはバトルをせずあなたにダメージを与える）
-- 【自】：あなたのメインフェイズ開始時、あなたのトラッシュから＜怪異＞のシグニを１枚まで対象とし、場にあるこのシグニをゲームから除外する。そうした場合、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 자기가 어택할 때는 배틀한다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_BLOCK)
  e1:SetRange(LOCATION_SIGNI)
  c:RegisterEffect(e1)
  -- 대상이 없어도 이 시그니는 제외(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KAII),tp,LOCATION_TRASH,0,0,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local h,tc=e:GetHandler(),Duel.GetFirstTarget()
    if not h:IsLocation(LOCATION_SIGNI) or Duel.Exclude(h)==0 then return end
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
