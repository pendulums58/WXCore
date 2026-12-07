-- WX25-P1-003 炎剣之舞
-- 《リコレクトアイコン》［４枚以上］あなたのセンタールリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【起】エクシード１：対戦相手のセンタールリグがレベル３以上の場合、対戦相手のエナゾーンから、カード１枚と、それと共通する色を持たないカードを１枚まで対象とし、それらをトラッシュに置く。
-- 【起】エクシード１：対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】エクシード２：対戦相手のライフクロス１枚をクラッシュする。』
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 얻는 【起】: {n=エクシード, op=처리, tg=대상(없어도 된다)}. 《ターン１回》가 없어 코스트만 되면 몇 번이든(FAQ 1)
local ABILITIES={
  {n=1,op=function(e,tp)
    -- 《サーバント #》는 색이 없어 어느 카드와도 공통 색이 없다(FAQ 2)
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if not lc or lc:GetLevel()<3 then return end
    local a=Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
    if not a then return end
    local cols={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
    local b=Duel.SelectTarget(tp,function(x)
      if x==a then return false end
      for _,k in ipairs(cols) do if x:IsColor(k) and a:IsColor(k) then return false end end
      return true
    end,tp,0,LOCATION_ENA,0,1,nil):GetFirst()
    local g=Group.CreateGroup(a)
    if b then g:AddCard(b) end
    Duel.SendToTrash(g,REASON_EFFECT)
  end},
  {n=1,tg=aux.BanishPowerTarget(12000),op=aux.BanishOp},
  {n=2,op=function(e,tp) Duel.Crush(1-tp,1) end}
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
