-- WXDi-P12-068 コードライド ジンリキ//ディソナ
-- 【ライズ】あなたの《ディソナアイコン》のシグニ１体の上に置く（この条件を満たさなければ場に出せない）
-- 【自】：あなたのアタックフェイズ開始時、このシグニの下にあるシグニ１枚と同じレベルの対戦相手のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,function(x) return x:IsSetCard(SET_DISSONA) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lv={}
    for x in e:GetHandler():GetUnderGroup():Iter() do if x:IsSigni() then lv[x:GetLevel()]=true end end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and lv[x:GetLevel()] end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
