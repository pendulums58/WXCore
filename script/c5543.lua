-- WXDi-P10-040 コードオーダー　エルドラ//メモリア
-- 【常】：【シャドウ（このシグニの下にあるシグニと同じレベルのシグニ）】
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、このシグニの下からスペルを好きな枚数トラッシュに置く。ターン終了時まで、それのパワーをこの方法でトラッシュに置いたカード１枚につき－5000する。
-- 【起】《ターン１回》《青×0》：あなたのデッキの上からカードを３枚見る。その中からスペルと青のシグニをそれぞれ１枚までこのシグニの下に置き、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 아래 카드만(【アクセ】·【ソウル】은 아니다, FAQ 1). 레벨이 여럿이면 모두(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x)
    if not (x and x:IsSigni()) then return false end
    for u in e:GetHandler():GetUnderGroup():Iter() do
      if u:IsSigni() and u:GetLevel()==x:GetLevel() then return true end
    end
    return false
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local sp=e:GetHandler():GetUnderGroup():Filter(function(x) return x:IsType(TYPE_SPELL) end,nil)
    local g=Duel.SelectCards(tp,sp,0,sp:GetCount())
    local n=g:GetCount()>0 and Duel.SendToTrash(g,REASON_EFFECT) or 0
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,-5000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  -- 한쪽만 둬도 된다. 앞면으로 둔다(FAQ 3·4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetOperation(function(e,tp)
    local h,g=e:GetHandler(),Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sp=Duel.SelectCards(tp,g:Filter(function(x) return x:IsType(TYPE_SPELL) end,nil),0,1)
    local bl=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end,nil),0,1)
    sp:Merge(bl)
    if sp:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,sp) end
    local r=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if r:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,r),false) end
  end)
  c:RegisterEffect(e3)
end
