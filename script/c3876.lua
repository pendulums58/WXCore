-- WX25-P1-004 条炎反射
-- ブースト―《赤》《無》《無》《無》（このアーツを使用する際、使用コストとして追加で《赤》《無》《無》《無》を支払ってもよい）
-- このターン、次に対戦相手のルリグによってあなたのライフクロス１枚がクラッシュされたとき、対戦相手のライフクロス１枚をクラッシュする。あなたがブーストしていた場合、このターン、次に対戦相手のシグニによってあなたのライフクロス１枚がクラッシュされたとき、対戦相手のライフクロス１枚をクラッシュする。
local s,id=GetID()
local BOOST="{R}{C}{C}{C}"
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
  -- 루리그·시그니 각각 「次に」 한 번. 【ランサー】 크러시도 시그니에 의한 것(FAQ 3)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local function once(lrig)
      local done=false
      -- [の間] 「このターン、次に」
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      e1:SetDescription(aux.Ability(id,0))
      e1:SetCode(EVENT_CRUSHED)
      e1:SetCondition(function(e2,tp2,eg,ep)
        local k=Duel.GetCrusher()
        return not done and ep==tp2 and k and k:GetControler()~=tp2 and (lrig and k:IsType(TYPE_LRIG) or not lrig and k:IsSigni())
      end)
      e1:SetOperation(function(e2,tp2) done=true Duel.Crush(1-tp2,1) end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
    once(true)
    if e:GetLabel()==1 then once(false) end
  end)
  c:RegisterEffect(e1)
end
