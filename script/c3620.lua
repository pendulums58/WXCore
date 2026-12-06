-- WX24-P4-038 憧れへの挑戦
-- ターン終了時まで、あなたのすべてのルリグは以下の能力を得る。
-- 『【起】《ターン１回》《ダウン》：あなたのトラッシュからこのルリグと共通する色を持つシグニ１枚を対象とし、それを場に出す。
-- 【起】《ターン１回》《ダウン》：このルリグと同じレベルの対戦相手のシグニ１体を対象とし、それをバニッシュする。』
local s,id=GetID()
local function share(a,b)
  for _,k in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do
    if a:IsColor(k) and b:IsColor(k) then return true end
  end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 어시스트도 각각 얻는다(FAQ 1). 그로우하면 사라진다(FAQ 2)
  e1:SetOperation(function(e,tp)
    for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      -- [まで] ターン終了時まで
      local a=Effect.CreateEffect(l)
      a:SetType(EFFECT_TYPE_IGNITION)
      a:SetDescription(aux.Stringid(id,0))
      a:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
      a:SetCountLimit(1)
      a:SetCost(aux.SelfDownCost)
      a:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        local h=e2:GetHandler()
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() and share(x,h) end,tp2,LOCATION_TRASH,0,1,1,nil)
      end)
      a:SetOperation(function(e2,tp2)
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsRelateToEffect(e2) then Duel.PutOnField(tc,tp2) end
      end)
      a:SetReset(RESET_PHASE+PHASE_END)
      l:GrantEffect(a)
      local b=Effect.CreateEffect(l)
      b:SetType(EFFECT_TYPE_IGNITION)
      b:SetDescription(aux.Stringid(id,1))
      b:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
      b:SetCountLimit(1)
      b:SetCost(aux.SelfDownCost)
      b:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        local lv=e2:GetHandler():GetLevel()
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp2,0,LOCATION_SIGNI,1,1,nil)
      end)
      b:SetOperation(aux.BanishOp)
      b:SetReset(RESET_PHASE+PHASE_END)
      l:GrantEffect(b)
    end
  end)
  c:RegisterEffect(e1)
end
