-- WX25-P1-062 幻怪姫　CARD LUCK
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたがアーツを使用していた場合、以下の２つから１つを選ぶ。①対戦相手のデッキの上からカードを４枚トラッシュに置く。②あなたのエナゾーンから＜怪異＞のシグニ２枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【アサシン（パワー12000以下のシグニ）】を得る。
-- 【出】：あなたの場に《創造の針姫　ヤミノ＝Ⅲ》がいる場合、あなたのトラッシュから黒の＜怪異＞のシグニ１枚を対象とし、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetArtsUsedCount(tp)>0 end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,4),REASON_EFFECT)
      return
    end
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KAII),tp,LOCATION_ENA,0,nil)
    if g:GetCount()<2 or not h:IsLocation(LOCATION_SIGNI) or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)<2 then return end
    -- [まで] ターン終了時まで 【アサシン（パワー12000以下のシグニ）】(FAQ 1)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=12000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3892) end,tp,LOCATION_LRIG,0,nil):GetCount()>0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) and x:IsClass(0,RACE_KAII) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e2)
end
