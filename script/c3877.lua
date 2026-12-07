-- WX25-P1-005 シューティング・スター
-- 《リコレクトアイコン》［４枚以上］あなたのセンタールリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【起】エクシード１（あなたのルリグの下からカードを１枚ルリグトラッシュに置く）：カードを４枚引き、手札を２枚捨てる。
-- 【起】エクシード１：対戦相手のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、それをバニッシュする。
-- 【起】エクシード２：対戦相手のルリグ１体を対象とし、それを凍結する。対戦相手は手札を２枚捨てる。』
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 얻는 【起】: {n=エクシード, op=처리, tg=대상(없어도 된다)}. 《ターン１回》가 없어 코스트만 되면 몇 번이든(FAQ 1)
local ABILITIES={
  {n=1,op=function(e,tp)
    Duel.Draw(tp,4)
    aux.Discard(tp,2)
  end},
  {n=1,tg=function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    end,op=function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp) and aux.Discard(1-tp,3)==3 then return end
    Duel.Banish(tc)
  end},
  {n=2,tg=function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
    end,op=function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
    aux.Discard(1-tp,2)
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
