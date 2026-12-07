-- WX25-P1-008 千里同風
-- ブースト―《緑》《無》《無》（このアーツを使用する際、使用コストとして追加で《緑》《無》《無》を支払ってもよい）
-- このターン、次にあなたがルリグによってダメージを受ける場合、代わりにダメージを受けない。あなたがブーストしていた場合、このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
local BOOST="{G}{C}{C}"
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- ブースト: 사용 선언 때 추가 코스트를 낼지 묻는다(label 1 = ブーストした)
  e1:SetDeclare(function(e,tp)
    e:SetLabel(0)
    local base=Duel.GetUseCost()
    if Duel.CanPayEna(tp,base..BOOST) and Duel.SelectYesNo(tp) then
      e:SetLabel(1)
      Duel.SetUseCost(base..BOOST)
    end
  end)
  e1:SetOperation(function(e,tp)
    for _,v in ipairs(e:GetLabel()==1 and {aux.DAMAGE.LRIG,aux.DAMAGE.SIGNI} or {aux.DAMAGE.LRIG}) do
      -- [の間] 「このターン、次に」
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_NO_DAMAGE)
      e1:SetProperty(EFFECT_FLAG_NEXT_USE)
      e1:SetTargetRange(1,0)
      e1:SetValue(v)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e1)
end
