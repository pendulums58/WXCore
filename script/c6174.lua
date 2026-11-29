-- WXEX2-61 太陽の射手　アルジュナ
-- 【ライズ】あなたのレベル２以下の赤のシグニ１体の上に置く
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュから対象のレベル３以下の＜武勇＞のシグニ１枚を対象のあなたの《ライズアイコン》を持つシグニ１体の下に置く。
-- 【起】《ターン１回》このシグニの下からカード１枚をトラッシュに置く：《ライズアイコン》を持つあなたのシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,function(x) return x:IsSigni() and x:GetLevel()<=2 and x:IsColor(COLOR_RED) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return aux.ClassFilter(0,RACE_BUYU)(x) and x:GetLevel()<=3 end,tp,LOCATION_TRASH,0,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local card,host
    for x in Duel.GetTargets():Iter() do if x:IsLocation(LOCATION_SZONE) then host=x else card=x end end
    if card and host and card:IsRelateToEffect(e) and host:IsRelateToEffect(e) then Duel.PutUnder(host,card) end
  end)
  c:RegisterEffect(e1)
  -- 아래 카드는 ライズ·「下に置く」로 놓인 것(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=e:GetHandler():GetUnderGroup()
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end
  end)
  c:RegisterEffect(e2)
end
