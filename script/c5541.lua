-- WXDi-P10-038 プリパラアイドル　紫京院ひびき
-- 【自】：あなたのアタックフェイズ開始時、カードを２枚引き、＜プリパラ＞のシグニを１枚捨てるか手札を２枚捨てる。
-- 【自】：このシグニがバニッシュされたとき、対戦相手は手札を１枚捨てる。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- ＜プリパラ＞를 포함한 2장을 버려도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()==0 then return end
    local pri=h:Filter(aux.ClassFilter(0,RACE_PRIPARA),nil)
    -- 둘 중 할 수 있는 것. 둘 다 되면 1장(＜プリパラ＞)이나 2장을 고른다
    Duel.SetSelectCheck(function(g)
      if g:GetCount()==1 then return pri:IsContains(g:GetFirst()) or h:GetCount()==1 end
      return true
    end)
    local min=pri:GetCount()>0 and 1 or math.min(2,h:GetCount())
    Duel.SendToTrash(Duel.SelectDiscard(tp,min,math.min(2,h:GetCount())),REASON_EFFECT+REASON_DISCARD)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.Down(tc) end
    end
  end)
  c:RegisterEffect(e3)
end
