-- WX25-P1-010 アンシエント・スラッシュ
-- ブースト―《黒》《無》（このアーツを使用する際、使用コストとして追加で《黒》《無》を支払ってもよい）
-- このターン、次にあなたがシグニによってダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。あなたがブーストしていた場合、対戦相手のデッキの上からカードを８枚トラッシュに置く。
local s,id=GetID()
local BOOST="{B}{C}"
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
  -- 상대 덱 8장은 쓸 때(FAQ 1)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」 시그니에 의한 데미지
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetLabel(3)
    e1:SetTarget(function(e2,x) return x:IsSigni() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    if e:GetLabel()==1 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,8),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
