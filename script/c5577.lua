-- WXDi-P11-006 アロス・ピルルク　MIRA
-- 【自】：あなたがシグニを１枚捨てたとき、あなたのチェックゾーンにあるカードが４枚以下の場合、そのシグニをトラッシュからチェックゾーンに置いてもよい。
-- （チェックゾーンにあるカードはターン終了時にトラッシュに置かれる）
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたのチェックゾーンにあるカード１枚につき－1000する。その後、あなたのチェックゾーンから《ガードアイコン》を持たないカードを１枚まで対象とし、それを手札に加える。
-- 【起】《ゲーム１回》《青×0》：カードを３枚引き、手札を２枚捨てる。
local s,id=GetID()
function s.check(tp) return Duel.GetMatchingGroup(nil,tp,LOCATION_CHECK,0,nil) end
function s.initial_effect(c)
  -- 1장마다 트리거하고 차례로 발동한다. 5장이 되면 더 놓지 못한다(FAQ 2). 놓아도 라이프 버스트는 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_DISCARD~=0 and eg:Filter(function(x) return x:GetOwner()==tp and x:IsSigni() end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg)
    for x in eg:Iter() do
      if x:GetOwner()==tp and x:IsSigni() and x:IsLocation(LOCATION_TRASH) and s.check(tp):GetCount()<=4 and Duel.SelectYesNo(tp) then
        Duel.SendToCheck(x)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=s.check(tp):GetCount()
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,-1000*n) end  -- [まで] ターン終了時まで
    local h=Duel.SelectTarget(tp,function(x) return not x:HasGuardIcon() end,tp,LOCATION_CHECK,0,0,1,nil):GetFirst()
    if h then Duel.SendToHand(h) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,2)
  end)
  c:RegisterEffect(e3)
end
