-- PR-Di011 salvage　the　future (ピース)
-- 【使用条件】【チーム】＜DIAGRAM＞＆全員レベル１以上
-- あなたのレベル３のルリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【自】：このルリグがアタックしたとき、以下の２つから１つを選ぶ。
-- ①対戦相手のデッキの上からカードを１５枚トラッシュに置く。
-- ②あなたのトラッシュから《ガードアイコン》を持たないシグニを３枚まで対象とし、それらを手札に加える。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.team(tp,"DIAGRAM") end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and x:GetLevel()==3 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local t=Effect.CreateEffect(e:GetHandler())
    t:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,0))
    t:SetCode(EVENT_ATTACK)
    t:SetOperation(function(e2,tp2)
      if Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
        -- 15장보다 적으면 전부 두고 리프레시(FAQ 2)
        Duel.SendToTrash(Duel.GetDecktopGroup(1-tp2,15),REASON_EFFECT)
      else
        local g=Duel.SelectTarget(tp2,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp2,LOCATION_TRASH,0,0,3,nil)
        if g:GetCount()>0 then Duel.SendToHand(g) end
      end
    end)
    t:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(t)
  end)
  c:RegisterEffect(e1)
end
function s.team(tp,name)
  if not Duel.IsTeam(tp,name) then return false end
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
    if x:GetLevel()<1 then return false end
  end
  return true
end
