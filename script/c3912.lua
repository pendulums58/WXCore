-- WX25-P1-054 轟中砲　ヘッケラ
-- 《クロスアイコン》《爆左砲　コック》の右か《爆右砲　セイデル》の左
-- 【起】《ターン１回》アップ状態の＜ウェポン＞のシグニ１体をダウンする：【エナチャージ１】
-- 【クロス自】《ターン１回》：このシグニが《ヘブン》したとき、あなたの場に《合炎奇炎　タマヨリヒメ之参》がいる場合、あなたのエナゾーンから＜ウェポン＞のシグニ２枚をトラッシュに置いてもよい。そうした場合、対戦相手にダメージを与える。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddCross(c,3932,CROSS_RIGHT)
  aux.AddCross(c,3933,CROSS_LEFT)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() and x:IsClass(0,RACE_WEAPON) end,tp,LOCATION_SIGNI,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.Down(Duel.SelectCards(tp,g,1,1):GetFirst(),REASON_COST)
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  -- 두 크로스는 따로. 《ターン１回》(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_HEAVEN)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg)
    return eg:IsContains(e:GetHandler()) and Duel.GetMatchingGroup(function(x) return x:IsCardName(3884) end,tp,LOCATION_LRIG,0,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_WEAPON),tp,LOCATION_ENA,0,nil)
    if g:GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)==2 then Duel.Damage(1-tp) end
  end)
  c:RegisterEffect(e2)
end
