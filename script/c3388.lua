-- WX24-P1-048 凶魔姫　アンナ・ミラージュ
-- 【自】：あなたのシグニ１体がバニッシュされたとき、対戦相手のデッキの一番上のカードをトラッシュに置く。（このシグニがバニッシュされたときも発動する）
-- 【自】：このシグニがアタックしたとき、あなたの場に《挟界の閻魔　ウリス》がいる場合、対戦相手は自分のシグニ１体を選びバニッシュする。
-- 【出】：あなたの他の＜悪魔＞のシグニ２体を場からトラッシュに置かないかぎり、このシグニをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 자신이 바니시될 때는 떠나기 전의 능력으로 트리거(코어)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:GetPreviousControler()==tp end)
  e1:SetOperation(function(e,tp) Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,1),REASON_EFFECT) end)
  c:RegisterEffect(e1)
  -- 대상이 아니라 【シャドウ】를 가진 시그니도 고른다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3358) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
    if g:GetCount()>0 then Duel.Banish(Duel.SelectCards(1-tp,g,1,1)) end
  end)
  c:RegisterEffect(e2)
  -- 강제(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_AKUMA) end,tp,LOCATION_SIGNI,0,nil)
    if g:GetCount()>=2 and Duel.SelectYesNo(tp) then
      Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)
    elseif h:IsLocation(LOCATION_SIGNI) then
      Duel.Down(h)
    end
  end)
  c:RegisterEffect(e3)
end
