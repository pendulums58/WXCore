-- WX26-P1-051 アイヤイ　ゲコゲコ
-- 【出】：対戦相手のすべてのシグニをデッキに加えてシャッフルする。対戦相手はデッキの上からカードを５枚見て、その中からシグニを３枚まで場に出し、残りを好きな順番でデッキの一番下に置く。それらのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local opp=1-tp
    local sg=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,opp,LOCATION_SZONE,0,nil)
    Duel.SendToDeckShuffle(sg,opp)
    local g=Duel.GetDecktopGroup(opp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(opp,g)
    local cands=g:Filter(function(x) return x:IsSigni() end,nil)
    if cands:GetCount()>0 then
      local picks=Duel.SelectCards(opp,cands,0,math.min(3,cands:GetCount()))
      for x in picks:Iter() do Duel.PutOnField(x,opp,true) end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(opp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
