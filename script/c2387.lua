-- WX10-008 白羅星　プルート
-- 【出現条件】 《アタックフェイズアイコン》＜宇宙＞のシグニ３枚をあなたのエナゾーンからトラッシュに置く
-- 【常】：このシグニがバニッシュされる場合、ルリグデッキに戻る代わりにルリグトラッシュに置かれる。
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddResonaProc(c,3,function(x) return x:IsSigni() and (x:IsClass(0,RACE_UCHU)) end,LOCATION_ENA,TIMING_ATTACK)
  -- [の間] 【常】
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_SINGLE)
  e9:SetDescription(aux.Ability(id,1))
  e9:SetCode(EFFECT_MOVE_REDIRECT)
  e9:SetValue(aux.REDIRECT.RESONA_TO_LTRASH)
  e9:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e9)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,2))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_CANNOT_ATTACK)
        e1:SetReset(RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e1) end
  end)  -- [まで] ターン終了時まで
  c:RegisterEffect(e1)
end
