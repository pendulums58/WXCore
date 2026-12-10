-- SPDi43-06 大罠　Ｙリコーダーガン
-- 【自】：このシグニがアタックしたとき、対戦相手は《無》《無》を支払ってもよい。そうした場合、このアタックを無効にする。
-- 【起】アップ状態の他のシグニ１体をダウンする：あなたの場に《ゆかゆか☆さんさんきらきら》がいる場合、次の対戦相手のターン終了時まで、このシグニは【アサシン（レベル２以下のシグニ）】か【シャドウ（レベル３以上のシグニ）】を得る。
local s,id=GetID()
local YUKAYUKA=924
function s.initial_effect(c)
  -- 「あなたの効果によってシグニのアタックは無効にならない」가 있으면 무효가 안 된다(FAQ 1, NegateAttack이 본다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    if Duel.CanPayEna(o,"{C}{C}") and Duel.SelectYesNo(o) and Duel.PayEna(o,"{C}{C}") then Duel.NegateAttack() end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() end,tp,LOCATION_SIGNI,0,e:GetHandler())
    if chk==0 then return g:GetCount()>0 end
    Duel.Down(Duel.SelectCards(tp,g,1,1):GetFirst(),REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    if Duel.GetMatchingGroup(function(x) return x:IsCardName(YUKAYUKA) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return end
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번)
    local k=Effect.CreateEffect(h)
    k:SetType(EFFECT_TYPE_SINGLE)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      k:SetCode(EFFECT_ASSASSIN)
      k:SetValue(function(e2,x) return x~=nil and x:IsSigni() and x:GetLevel()<=2 end)
    else
      k:SetCode(EFFECT_SHADOW)
      k:SetValue(function(e2,src) return src~=nil and src:IsSigni() and src:GetLevel()>=3 end)
    end
    k:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(k)
  end)
  c:RegisterEffect(e2)
end
