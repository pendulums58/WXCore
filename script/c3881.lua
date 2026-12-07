-- WX25-P1-009 リコレクション・クリエイト
-- 《リコレクトアイコン》［４枚以上］あなたのセンタールリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【起】エクシード１：ターン終了時まで、対戦相手のすべてのシグニのパワーを－3000する。対戦相手のデッキの上からカードを３枚トラッシュに置く。
-- 【起】エクシード１：表記されているパワーと異なるパワーの対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】エクシード２：あなたのトラッシュからシグニを３枚まで対象とし、それらを場に出す。』
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 얻는 【起】: {n=エクシード, op=처리, tg=대상(없어도 된다)}. 《ターン１回》가 없어 코스트만 되면 몇 번이든(FAQ 1)
local ABILITIES={
  {n=1,op=function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do aux.AddPower(e,x,-3000) end
    Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,3),REASON_EFFECT)
  end},
  {n=1,tg=function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()~=x:GetOriginalPower() end,tp,0,LOCATION_SIGNI,1,1,nil)
    end,op=aux.BanishOp},
  {n=2,op=function(e,tp)
    local g=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,3,nil)
    for x in g:Iter() do Duel.PutOnField(x,tp) end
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
