-- WX25-P1-007 心地光明
-- 《リコレクトアイコン》［４枚以上］あなたのセンタールリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【起】エクシード１：あなたのトラッシュから《ガードアイコン》を持たないカードを２枚まで対象とし、それらをエナゾーンに置く。
-- 【起】エクシード１：対戦相手のレベル３以上のシグニ１体を対象とし、それをバニッシュする。
-- 【起】エクシード２：【エナチャージ３】をする。その後、あなたのエナゾーンからカードを３枚まで対象とし、それらを手札に加える。』
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 얻는 【起】: {n=エクシード, op=처리, tg=대상(없어도 된다)}. 《ターン１回》가 없어 코스트만 되면 몇 번이든(FAQ 1)
local ABILITIES={
  {n=1,op=function(e,tp)
    local g=Duel.SelectTarget(tp,function(x) return not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
    if g:GetCount()>0 then Duel.SendToEna(g) end
  end},
  {n=1,tg=function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=3 end,tp,0,LOCATION_SIGNI,1,1,nil)
    end,op=aux.BanishOp},
  {n=2,op=function(e,tp)
    Duel.EnaCharge(tp,3)
    local g=Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,3,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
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
