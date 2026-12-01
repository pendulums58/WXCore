-- WXDi-P02-001 幻影と稲光 (ピース)
-- 【使用条件】あなたの場に白と緑のルリグがいる
-- 以下の２つから１つを選ぶ。
-- ①あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋5000する。
-- ②対戦相手のターンの場合、あなたのシグニ１体を対象とし、ターン終了時まで、それは【シャドウ】を得る。（そのシグニは対戦相手によって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_WHITE) and s.has(tp,COLOR_GREEN) end)
  -- ②는 상대 턴에만 고를 수 있다
  e1:SetDeclare(function(e,tp)
    local m=0
    if Duel.GetTurnPlayer()~=tp then m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then
      aux.AddPower(e,tc,5000)  -- [まで] ターン終了時まで
    else
      aux.GrantKeyword(e,tc,EFFECT_SHADOW)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
