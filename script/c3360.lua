-- WX24-P1-017 ファイティング・アーム
-- あなたのデッキの上からカードを５枚見る。その中から＜アーム＞のシグニを１枚まで公開し手札に加え、＜アーム＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。ターン終了時まで、この方法で場に出たシグニは「【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、このシグニをアップし、ターン終了時まで、このシグニは能力を失う。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=aux.ClassFilter(0,RACE_ARM)
    local a=Duel.SelectCards(tp,g:Filter(f,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,g:Filter(function(x) return f(x) and x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    if b then Duel.PutOnField(b,tp) end
    local placed=b and b:IsLocation(LOCATION_SIGNI)
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if not placed then return end
    -- [まで] ターン終了時まで 「【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、…能力を失う。」. 【シュート】로 트래시에 가도 바니시는 한 것(FAQ 1)
    local h=e:GetHandler()
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EVENT_BANISHED)
    g1:SetRange(LOCATION_SIGNI)
    g1:SetCondition(function(e2,tp2,eg,ep,ev,re,r) return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e2:GetHandler() end)
    g1:SetOperation(function(e2)
      local x=e2:GetHandler()
      if not x:IsLocation(LOCATION_SIGNI) then return end
      Duel.Up(x)
      local e3=Effect.CreateEffect(x)
      e3:SetType(EFFECT_TYPE_SINGLE)
      e3:SetCode(EFFECT_LOSE_ABILITY)
      e3:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e3)
    end)
    g1:SetReset(RESET_PHASE+PHASE_END)
    b:GrantEffect(g1)
  end)
  c:RegisterEffect(e1)
end
