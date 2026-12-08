-- WX26-P1-093 中罠　スリープガス
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜トリック＞のシグニがある場合、アップ状態のこのシグニをダウンしてもよい。そうした場合、カードを１枚引き、あなたの手札からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置する。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_TRICK) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) and h:IsUp() and Duel.SelectYesNo(tp) then
      Duel.Down(h,REASON_EFFECT) if h:IsDown() then
        Duel.Draw(tp,1)
        local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
        if hg:GetCount()>0 then
          local pick=Duel.SelectCards(tp,hg,0,1):GetFirst()
          if pick then Duel.SetMagicBox(pick,tp) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then Duel.Down(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
