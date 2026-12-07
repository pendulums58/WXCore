-- WX25-P1-006 ビッグ・キャット
-- ブースト―《青》《無》（このアーツを使用する際、使用コストとして追加で《青》《無》を支払ってもよい）
-- 対戦相手のパワー10000以下のシグニ１体を対象とし、それをダウンする。あなたがブーストしていた場合、カードを４枚引き、手札を２枚捨てる。
local s,id=GetID()
local BOOST="{U}{C}"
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
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
    if e:GetLabel()==1 then
      Duel.Draw(tp,4)
      aux.Discard(tp,2)
    end
  end)
  c:RegisterEffect(e1)
end
