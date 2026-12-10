-- PR-Di005 ENDLESS-PUNCHLINE (ピース)
-- 【使用条件】【チーム】＜Card Jockey＞＆全員レベル１以上
-- あなたのレベル３のルリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【常】：このルリグはダウン状態でもアタックでき、１ターンにこのルリグがアタックできる上限は３になる。
-- 【自】《ターン１回》：このルリグがアタックしたとき、あなたのデッキをシャッフルし一番上を公開する。そのカードがレベル１のシグニの場合、このターン、このルリグがアタックできる上限を２減らす。そのカードがレベル２のシグニの場合、このターン、このルリグがアタックできる上限を１減らす。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.team(tp,"Card Jockey") end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and x:GetLevel()==3 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 「ダウン状態でもアタックでき」
    local d=Effect.CreateEffect(h)
    d:SetType(EFFECT_TYPE_SINGLE)
    d:SetCode(EFFECT_ATTACK_DOWN)
    d:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(d)
    -- [まで] 「アタックできる上限は３」. 아래 【自】가 줄이고, 업해도 넘지 못한다(FAQ 2·3)
    local n=Effect.CreateEffect(h)
    n:SetType(EFFECT_TYPE_SINGLE)
    n:SetCode(EFFECT_ATTACK_COUNT)
    n:SetLabel(3)
    n:SetValue(function(e2) return e2:GetLabel() end)
    n:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(n)
    local t=Effect.CreateEffect(h)
    t:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,0))
    t:SetCode(EVENT_ATTACK)
    t:SetCountLimit(1)
    t:SetOperation(function(e2,tp2)
      aux.ShuffleDeck(tp2)
      local top=Duel.GetDecktopGroup(tp2,1)
      local x=top:GetFirst()
      if not x then return end
      Duel.RevealCards(top)
      if x:IsSigni() and x:GetLevel()==1 then n:SetLabel(n:GetLabel()-2)
      elseif x:IsSigni() and x:GetLevel()==2 then n:SetLabel(n:GetLabel()-1) end
    end)
    t:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(t)
  end)
  c:RegisterEffect(e1)
end
-- 【チーム】＜X＞＆全員レベル１以上
function s.team(tp,name)
  if not Duel.IsTeam(tp,name) then return false end
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
    if x:GetLevel()<1 then return false end
  end
  return true
end
