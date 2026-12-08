-- WX26-P1-053 幻闘怪姫　スノークイーン
-- 【常】：あなたの場に《ドーナ　SUNNY》がいるかぎり、あなたの＜怪異＞のシグニのパワーを＋2000し、それらは「【自】：このシグニが場を離れたとき、あなたの手札からこのシグニより低いレベルを持つ＜怪異＞のシグニ１枚をダウン状態で場に出してもよい。そのシグニの【出】能力は発動しない。」を得る。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：対戦相手のパワー5000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local function has_dona(tp)
  return Duel.GetMatchingGroup(function(x) return x:GetCode()==4286 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
function s.initial_effect(c)
  -- [の間] あなたの場に《ドーナ　SUNNY》がいるかぎり、あなたの＜怪異＞のシグニのパワーを＋2000
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetCondition(function(e) return has_dona(e:GetHandlerPlayer()) end)
  e1:SetTarget(function(e,x) return x:IsClass(0, RACE_KAII) end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- [の間] あなたの＜怪異＞のシグニは【自】を得る
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  g:SetCode(EVENT_LEAVE_FIELD)
  g:SetOperation(function(e,tp)
    local lv=e:GetHandler():GetLevel()
    local cands=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_KAII) and x:GetLevel()<lv end,tp,LOCATION_HAND,0,nil)
    if cands:GetCount()==0 then return end
    local tc=Duel.SelectCards(tp,cands,1,1):GetFirst()
    if tc then Duel.PutOnField(tc,tp,true,true) end
  end)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetCondition(function(e) return has_dona(e:GetHandlerPlayer()) end)
  e2:SetTarget(function(e,x) return x:IsClass(0, RACE_KAII) end)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCoinCost(2)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
