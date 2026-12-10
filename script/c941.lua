-- SPDi43-18 幻獣神　Lターンテーブル
-- 【自】《ターン１回》：あなたの《DJ.LOVIT 3rdVerse-ULT》がダウンしたとき、対戦相手のエナゾーンからカード１枚を対象とし、それをトラッシュに置く。それが対戦相手のセンタールリグと共通する色を持つ場合、対戦相手は【エナチャージ１】をしてもよい。
-- 【自】：このシグニがアタックしたとき、対戦相手のエナゾーンにあるカードが４枚以下の場合、あなたのルリグ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをアップする。
local s,id=GetID()
local LOVIT=935
function s.initial_effect(c)
  -- 2체면 둘 다 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BECAME_DOWN)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:GetControler()==tp and x:IsCardName(LOVIT) and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local o=1-tp
    local center=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) end,o,LOCATION_LRIG,0,nil):GetFirst()
    local share=center and tc:GetColor()&center:GetColor()~=0
    Duel.SendToTrash(tc,REASON_EFFECT)
    if share and Duel.SelectYesNo(o) then Duel.EnaCharge(o,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()<=4 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}") then Duel.Up(tc) end
  end)
  c:RegisterEffect(e2)
end
