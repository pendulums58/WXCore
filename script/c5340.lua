-- WXDi-P07-008 武踊の記憶　リル
-- 【自】《ターン１回》：《ライズアイコン》を持つあなたのシグニ１体が場に出たとき、手札を１枚捨ててもよい。そうした場合、カードを１枚引く。
-- 【起】《ターン１回》《赤×0》：あなたの場にいるアシストルリグのレベルの合計が１以上の場合、《コインアイコン》を得る。４以上の場合、追加で《コインアイコン》を得る。
-- 【起】《ゲーム１回》《赤×0》：対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:IsSigni() and x:GetControler()==tp and x:HasRiseIcon()
  end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) and aux.Discard(tp,1)==1 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 상한 5장(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetOperation(function(e,tp)
    local sum=0
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ASSIST,0,nil):Iter() do sum=sum+x:GetLevel() end
    if sum>=1 then Duel.AddCoin(tp,sum>=4 and 2 or 1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
