-- WX25-P3-062 ドライ＝クレオパトラ
-- 【自】《自分ターン》：あなたの他の＜毒牙＞のシグニの効果によって対戦相手のシグニ１体のパワーが減ったとき、ターン終了時まで、このシグニのパワーを減った値と同じだけ＋（プラス）する。
-- 【自】：このシグニがアタックしたとき、あなたの場に《虚幸の冥者　ハナレ》がいる場合、対戦相手のシグニ１体を対象とし、あなたのエナゾーンから＜毒牙＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、それとこのシグニのパワーを－20000する。
local s,id=GetID()
local dokuga=aux.ClassFilter(0,RACE_DOKUGA)
function s.initial_effect(c)
  -- 실제로 줄어든 값(0 아래로는 줄지 않는다, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_POWER_DOWN)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetTurnPlayer()~=tp or rp~=tp or not re or ev<=0 then return false end
    local src=re:GetHandler()
    return src and src~=e:GetHandler() and dokuga(src) and eg:Filter(function(x) return x:GetControler()~=tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg,ep,ev)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,ev) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(4102) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    local ena=Duel.GetMatchingGroup(dokuga,tp,LOCATION_ENA,0,nil)
    if ena:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_EFFECT)
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-20000) end
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,-20000) end
  end)
  c:RegisterEffect(e2)
end
