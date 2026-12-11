-- WXDi-CP01-028 コード２４３４　西園チグサ
-- 【自】《ターン１回》：あなたのルリグ１体がアタックしたとき、あなたの場に＜バーチャル＞のシグニが３体ある場合、《白》《白》を支払ってもよい。そうした場合、そのルリグをアップし、ターン終了時まで、そのルリグは能力を失う。
-- 【出】《白》：あなたのデッキの上からカードを３枚見る。その中から＜バーチャル＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- 2체면 첫 어택에서 둘 다 발동해 횟수를 쓴다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()==tp and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG))
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if Duel.GetMatchingGroup(virtual,tp,LOCATION_SIGNI,0,nil):GetCount()<3 then return end
    if not (Duel.CanPayEna(tp,"{W}{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}{W}")) then return end
    Duel.Up(x)
    local l=Effect.CreateEffect(e:GetHandler())
    l:SetType(EFFECT_TYPE_SINGLE)
    l:SetCode(EFFECT_LOSE_ABILITY)
    l:SetReset(RESET_PHASE+PHASE_END)
    x:RegisterEffect(l)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}")
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,3,virtual,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
