-- WX25-P1-001 バブルス・ボマー
-- 《リコレクトアイコン》［４枚以上］あなたのセンタールリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【起】エクシード１：あなたのデッキの上からカードを５枚見る。その中からカードを２枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【起】エクシード１：対戦相手のパワー12000以下のシグニ１体を対象とし、それを手札に戻す。
-- 【起】エクシード２：ターン終了時まで、対戦相手のすべてのシグニは能力を失う。その後、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。』
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 얻는 【起】: {n=エクシード, op=처리, tg=대상(없어도 된다)}. 《ターン１回》가 없어 코스트만 되면 몇 번이든(FAQ 1)
local ABILITIES={
  {n=1,op=function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g,0,2)
    if a:GetCount()>0 then Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end},
  {n=1,tg=function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SIGNI,1,1,nil)
    end,op=function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end},
  {n=2,op=function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
  end}
}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if recollect(tp,4) then Duel.SelectTarget(tp,nil,tp,LOCATION_LRIG,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local lc=Duel.GetFirstTarget()
    if not (recollect(tp,4) and lc and lc:IsRelateToEffect(e)) then return end
    for i,a in ipairs(ABILITIES) do
      -- [まで] ターン終了時まで
      local g=Effect.CreateEffect(lc)
      g:SetType(EFFECT_TYPE_IGNITION)
      g:SetDescription(aux.Stringid(id,i-1))
      g:SetRange(LOCATION_LRIG)
      g:SetExceedCost(a.n)
      if a.tg then g:SetTarget(a.tg) end
      g:SetOperation(a.op)
      g:SetReset(RESET_PHASE+PHASE_END)
      lc:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end
