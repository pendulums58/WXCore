-- WXK11-003 ロック・ユアハート
-- このアーツは対戦相手のターンにしか使用できない。
-- 以下の２つから１つを選ぶ。
-- ①このターン、対戦相手の、アーツとスペルの使用コストは《無》《無》《無》増える。このアーツをルリグデッキに戻す。
-- ②このターン、対戦相手は自分のセンタールリグより低いレベルを持つシグニでアタックできない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetReset(RESET_PHASE+PHASE_END)
    if e:GetLabel()==0 then
      -- [の間] 「このターン」 컷인된 스펠은 이미 냈다(FAQ 1). 루리그 덱에 돌아가면 다시 쓸 수 있다(FAQ 2)
      e1:SetCode(EFFECT_REDUCE_COST)
      e1:SetTargetRange(0,1)
      e1:SetTarget(function(e2,x) return x:IsType(TYPE_ARTS) or x:IsType(TYPE_SPELL) end)
      e1:SetEnaCost("{C}")
      e1:SetValue(-3)
      Duel.RegisterEffect(e1,tp)
      if e:GetHandler():IsLocation(LOCATION_CHECK) then Duel.SendToLrigDeck(e:GetHandler()) end
    else
      -- [の間] 「このターン」 나중에 나온 시그니도(FAQ 3). 상대 자신의 센터 루리그와 비교(FAQ 4)
      e1:SetCode(EFFECT_CANNOT_ATTACK)
      e1:SetTargetRange(0,LOCATION_SZONE)
      e1:SetTarget(function(e2,x)
        local lc=Duel.GetMatchingGroup(nil,x:GetControler(),LOCATION_LRIG,0,nil):GetFirst()
        return x:IsSigni() and lc and x:GetLevel()<lc:GetLevel()
      end)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e1)
end
