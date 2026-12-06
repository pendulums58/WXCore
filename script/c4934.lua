-- WXDi-P01-035 コードハート　Ｐロマピ
-- 【チーム】＜Card Jockey＞
-- 【チーム常】：対戦相手は追加で《無》《無》を支払わないかぎり【ガード】ができない。
-- 【出】《白》：あなたのデッキの上からカードを３枚見る。その中からスペルと白のシグニをそれぞれ１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【チーム常】 2체면 겹친다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_GUARD_COST)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  e1:SetValue(2)  -- 《無》×2
  e1:SetCondition(function(e) return Duel.IsTeam(e:GetHandlerPlayer(),"Card Jockey") end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}")
  -- 덱이 3장보다 적으면 남은 만큼(FAQ 3)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local picked=Group.CreateGroup()
    for _,f in ipairs({function(x) return x:IsType(TYPE_SPELL) end,function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end}) do
      local x=Duel.SelectCards(tp,g:Filter(function(y) return f(y) and not picked:IsContains(y) end,nil),0,1):GetFirst()
      if x then picked:AddCard(x) end
    end
    if picked:GetCount()>0 then
      Duel.RevealCards(picked)
      Duel.SendToHand(picked)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
