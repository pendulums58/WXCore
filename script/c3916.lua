-- WX25-P1-058 コードラビリンス　タビノトビラ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、クラス１つを宣言する。ターン終了時まで、それはクラスを失い、宣言されたクラスを得る。
-- 【自】：このシグニがアタックしたとき、あなたの場に《紡ぎし冒険の扉　アト＝トレ》がいる場合、あなたの場にあるいずれかのシグニと共通するクラスを持つ対戦相手のシグニ１体を対象とし、《緑》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
local function shares(x,g)
  for y in g:Iter() do
    for _,k in ipairs(x:GetClasses()) do
      for _,k2 in ipairs(y:GetClasses()) do if k==k2 then return true end end
    end
  end
  return false
end
function s.initial_effect(c)
  -- 클래스 선언은 장에 있는 시그니 하나를 골라 「이 시그니와 같은 클래스」로 한다(FAQ 1이 허용하는 선언 방법. 임의 클래스 선언은 근사)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{C}") then return end
    local src=Duel.SelectCards(tp,Duel.GetMatchingGroup(function(x) return x:IsSigni() and #x:GetClasses()>0 end,tp,LOCATION_SIGNI,LOCATION_SIGNI,nil),1,1):GetFirst()
    if not src then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SET_CLASS)
    e1:SetValue(src:GetClasses()[1])
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3888) end,tp,LOCATION_LRIG,0,nil):GetCount()>0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local mine=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and shares(x,mine) end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{G}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
