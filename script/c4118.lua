-- WX25-P3-049 ワンデイ・ポリス
-- 以下の２つから１つを選ぶ。
-- ①このターン、あなたは対戦相手のルリグからのダメージによってゲームに敗北しない。
-- ②このターン、あなたは対戦相手のレベル２以下のシグニからのダメージによってゲームに敗北しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    local lrig=e:GetLabel()==0
    -- [の間] 「このターン」 데미지를 주는 카드로 본다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_LOSE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x)
      if x:GetControler()==tp then return false end
      if lrig then return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
      return x:IsSigni() and x:GetLevel()<=2
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
