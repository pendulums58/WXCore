-- WX26-P1-058 大罠　チュモーイ
-- 【自】：このシグニがアタックしたとき、あなたの場に《ゆうしょうあーや！Ⅲ》がいる場合、対戦相手のパワー10000以下のシグニ１体を対象とし、あなたのエナゾーンから＜トリック＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それを手札に戻す。
-- 【出】：あなたの【マジックボックス】を３つまで手札に戻す。あなたの手札からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置する。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:GetCode()==4293 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_TRICK) end,tp,LOCATION_ENA,0,nil)
    if eg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local sg=Duel.SelectCards(tp,eg,1,1)
      if sg:GetCount()>0 and Duel.SendToTrash(sg,REASON_EFFECT) then
        Duel.SendToHand(tc,REASON_EFFECT)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local traps=Duel.GetMatchingGroup(nil,tp,LOCATION_MAGICBOX,0,nil)
    if traps:GetCount()>0 then
      local sg=Duel.SelectCards(tp,traps,0,math.min(3,traps:GetCount()))
      if sg:GetCount()>0 then Duel.SendToHand(sg,REASON_EFFECT) end
    end
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then
      local pick=Duel.SelectCards(tp,hg,0,1):GetFirst()
      if pick then Duel.SetMagicBox(pick,tp) end
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCoinCost(2)
  e3:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e3)
end
