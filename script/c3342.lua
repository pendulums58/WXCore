-- WXDi-P10-044 コードラビリンス　ムジカ//メモリア
-- 【常】：アタックフェイズの間、このシグニの正面のシグニのパワーを－2000する。
-- 【常】：アタックフェイズの間、このシグニの正面のシグニがバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュから《ガードアイコン》を持たないシグニを２枚まで対象とし、それらをデッキに加えてもよい。そうした場合、デッキをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  local front=function(e,x) return x==e:GetHandler():GetFrontCard() end
  local atk=function() return Duel.GetPhase()==PHASE_ATTACK end
  -- [の間] 【常】 양쪽 턴의 어택 페이즈. 개시 시 트리거는 룰 바니시보다 먼저 트리거한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(front)
  e1:SetCondition(atk)
  e1:SetValue(-2000)
  c:RegisterEffect(e1)
  -- [の間] 【常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_MOVE_REDIRECT)
  e2:SetValue(aux.REDIRECT.BANISH_TO_TRASH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(0,LOCATION_SZONE)
  e2:SetTarget(front)
  e2:SetCondition(atk)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ATTACK)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckShuffle(g,tp)
  end)
  c:RegisterEffect(e3)
end
