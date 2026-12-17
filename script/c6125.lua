-- WXEX2-12 アロス・ピルルク　ＡＣＲＯ
-- 【常】：このルリグはあなたのルリグトラッシュにあるカード名に《ピルルク》を含むルリグの【起】能力を得る。
-- 【自】《ターン１回》：ガードステップ以外であなたが手札を１枚捨てたとき、カードを１枚引く。
-- 【起】手札から青のシグニを１枚捨てる：対戦相手は手札を１枚捨てる。
-- 【起】エクシード５：対戦相手は自分のルリグデッキを裏向きで２つの束に分ける。あなたはどちらかの束を見て、その中からアーツ１枚をルリグトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GAIN_ABILITIES)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_LTRASH,0)
  e1:SetTarget(function(e,l) return l:IsType(TYPE_LRIG) and l:IsSetCard(SET_PIRULUK) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_DISCARD~=0 and r&REASON_GUARD==0 and eg:Filter(function(x) return x:GetOwner()==tp end,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCost(aux.DiscardCost(1,function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end))
  e3:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_LRIG)
  e4:SetExceedCost(5)
  e4:SetOperation(function(e,tp)
    -- 상대가 루리그 덱을 보고 두 묶음으로 나눈다(FAQ 3): 한쪽 묶음을 고르게 한다. 나는 묶음 하나를 보고 아츠 1장
    local ld=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LDECK,0,nil)
    if ld:GetCount()==0 then return end
    local a=Duel.SelectCards(1-tp,ld,0,ld:GetCount())
    local b=ld:Filter(function(x) return not a:IsContains(x) end,nil)
    local pile=Duel.SelectPile(tp,a:GetCount(),b:GetCount())==0 and a or b
    Duel.ConfirmCards(tp,pile)
    local x=Duel.SelectCards(tp,pile:Filter(function(y) return y:IsType(TYPE_ARTS) end,nil),1,1):GetFirst()
    if x then Duel.SendToLrigTrash(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e4)
end
