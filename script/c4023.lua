-- WX25-P2-058 参ノ遊姫　ベイゴマ
-- 【自】：このシグニがアタックしたとき、そのアタック終了時、あなたの場に《アイヤイ★クイーン》がいる場合、あなたのエナゾーンからレベル２以下の＜遊具＞のシグニ１枚を対象とし、《緑》《緑》《無》を支払ってもよい。そうした場合、それと場にあるこのシグニの場所を入れ替える。それの【出】能力は発動しない。
-- 【出】：あなたの手札から＜遊具＞のシグニを２枚までエナゾーンに置く。
local s,id=GetID()
local function low_yugu(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetLevel()<=2 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h,done=e:GetHandler(),false
    local fid=h:GetFieldID()
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_ATTACK_END)
    e1:SetCondition(function(e2,tp2)
      return not done and Duel.GetMatchingGroup(function(x) return x:IsCardName(3995) end,tp2,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
    end)
    e1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      done=true
      Duel.SelectTarget(tp2,low_yugu,tp2,LOCATION_ENA,0,1,1,nil)
    end)
    -- 들어오는 시그니는 업 상태(FAQ 1)
    e1:SetOperation(function(e2,tp2)
      local y=Duel.GetFirstTarget()
      if not (y and y:IsRelateToEffect(e2)) or not h:IsLocation(LOCATION_SIGNI) or h:GetFieldID()~=fid or not Duel.CanPutInstead(y,h) then return end
      if not (Duel.CanPayEna(tp2,"{G}{G}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{G}{G}{C}")) then return end
      local z=h:GetZone()
      Duel.SendToEna(h)
      Duel.PutOnField(y,tp2,true,false,true,z)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.SelectCards(tp,Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_YUGU),tp,LOCATION_HAND,0,nil),0,2)
    if g:GetCount()>0 then Duel.SendToEna(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
