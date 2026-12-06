-- WXDi-P13-067 幻蟲　アトラス//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①あなたの場にあるすべてのシグニが《ディソナアイコン》の場合、対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②対戦相手の場に、シグニに付いているカードかシグニの下に置かれているカードがある場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
-- 「あなたの場にあるすべてのシグニが《ディソナアイコン》」: 1체 이상, 모두
function s.all(tp)
  local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not x:IsSetCard(SET_DISSONA) end,nil):GetCount()==0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ok,n
    if e:GetLabel()==0 then
      ok,n=s.all(tp),5000
    else
      ok=Duel.GetMatchingGroup(function(x) return x:IsSigni() and (x:GetAttachedGroup():GetCount()>0 or x:GetUnderGroup():GetCount()>0) end,tp,0,LOCATION_SZONE,nil):GetCount()>0
      n=8000
    end
    if ok then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=n end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
